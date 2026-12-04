"""Insert the original provider bytes as the first nested component section."""
from pathlib import Path
import subprocess
import sys

here = Path(__file__).resolve().parent
provider = (here / '../../checks/veriffi/artifacts/plus1/rocq-plus1.comp.wasm').read_bytes()
outer = subprocess.check_output(['wasm-tools', 'parse', here / 'linked.wat'])

def leb(n):
    return bytes([n]) if n < 128 else bytes([128 | (n % 128)]) + leb(n >> 7)

pos = 8
while pos < len(outer):
    section = outer[pos]
    start = pos
    pos += 1
    length = shift = 0
    while True:
        b = outer[pos]
        pos += 1
        length |= (b & 127) << shift
        if b < 128:
            break
        shift += 7
    if section == 4:
        Path(sys.argv[1]).write_bytes(outer[:start+1] + leb(len(provider)) + provider + outer[pos+length:])
        break
    pos += length
else:
    raise ValueError('missing provider section')
subprocess.run(['wasm-tools', 'validate', sys.argv[1]], check=True)
