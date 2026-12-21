import argparse
import json
import sys
import urllib.error
import urllib.request


def fail(message, code=1):
    print(message, file=sys.stderr)
    raise SystemExit(code)


def main():
    parser = argparse.ArgumentParser(description="OpenAI-compatible LLM request")
    parser.add_argument("--config", required=True)
    parser.add_argument("--input", required=True)
    parser.add_argument("--system", default="")
    args = parser.parse_args()

    try:
        with open(args.config, "r", encoding="utf-8") as handle:
            config = json.load(handle)
    except Exception as exc:
        fail(f"Unable to read configuration file: {exc}")

    base_url = str(config.get("base_url", "")).strip().rstrip("/")
    api_key = str(config.get("api_key", "")).strip()
    model = str(config.get("model", "")).strip()
    timeout = config.get("timeout", 60)

    if not base_url:
        fail("Missing base_url in configuration")
    if not api_key:
        fail("Missing api_key; please set it in llm-config.json")
    if not model:
        fail("Missing model in configuration")

    if base_url.endswith("/chat/completions"):
        endpoint = base_url
    else:
        endpoint = base_url + "/chat/completions"

    try:
        with open(args.input, "r", encoding="utf-8") as handle:
            prompt = handle.read()
    except Exception as exc:
        fail(f"Unable to read prompt file: {exc}")

    messages = []
    if args.system:
        messages.append({"role": "system", "content": args.system})
    messages.append({"role": "user", "content": prompt})

    payload = json.dumps({
        "model": model,
        "messages": messages,
        "temperature": 0.2,
        "stream": False,
    }, ensure_ascii=False).encode("utf-8")

    request = urllib.request.Request(
        endpoint,
        data=payload,
        headers={
            "Content-Type": "application/json",
            "Authorization": "Bearer " + api_key,
            "User-Agent": "gVim-LLM/1.0",
        },
        method="POST",
    )

    try:
        with urllib.request.urlopen(request, timeout=float(timeout)) as response:
            raw = response.read().decode("utf-8")
    except urllib.error.HTTPError as exc:
        detail = exc.read().decode("utf-8", errors="replace")
        fail(f"HTTP {exc.code}: {detail}")
    except urllib.error.URLError as exc:
        fail(f"Network request failed: {exc.reason}")
    except Exception as exc:
        fail(f"请求失败: {exc}")

    try:
        data = json.loads(raw)
        content = data["choices"][0]["message"]["content"]
    except Exception as exc:
        fail(f"Unable to parse API response: {exc}; raw response: {raw[:500]}")

    if isinstance(content, list):
        content = "\n".join(
            str(item.get("text", "")) for item in content if isinstance(item, dict)
        )
    if content is None:
        content = ""

    sys.stdout.write(str(content))


if __name__ == "__main__":
    main()
