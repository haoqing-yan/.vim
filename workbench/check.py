import subprocess,json,pathlib
assert pathlib.Path('calls.py').exists(), 'missing service analyzer'
x=json.loads(subprocess.check_output(['.venv/bin/python','calls.py','sample','OrderService.java']))
assert [e['text'] for e in x]==['OrderController.post → OrderService.place','OrderServiceImpl.place → PaymentService.charge'],x
assert [e['lnum'] for e in x]==[2,3];print('PASS',x)
