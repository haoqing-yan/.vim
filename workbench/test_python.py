import json,subprocess,pathlib
assert pathlib.Path('pycalls.py').exists(),'Python graph missing'
for focus in ['py-demo/services.py','ALL']:
 rows=json.loads(subprocess.check_output(['.venv/bin/python','pycalls.py','py-demo',focus,'python-demo.svg']))
 assert sorted(x['lnum'] for x in rows)==[5,11],rows
 assert 'PaymentService.charge' in pathlib.Path('python-demo.svg').read_text()
print('PASS')
