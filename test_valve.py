import time
from pymodbus.client.sync import ModbusTcpClient

client = ModbusTcpClient('172.16.0.4', port=502)

if client.connect():
    print("✓ Connected to Modbus server")
else:
    print("✗ Failed to connect to Modbus server")
    exit(1)

# Read initial state
print("Reading initial coil 0 state...")
result = client.read_coils(0, 1, unit=1)
if result.isError():
    print(f"✗ Error reading coils: {result}")
else:
    print(f"✓ Initial GPIO state: {result.bits[0]}")

# Turn GPIO ON
print("Writing coil 0 = True...")
result = client.write_coil(0, True, unit=1)
if result.isError():
    print(f"✗ Error writing coil: {result}")
else:
    print("✓ GPIO turned ON")

time.sleep(1)

# Read GPIO state - should be True
print("Reading coil 0 after turning ON...")
result = client.read_coils(0, 1, unit=1)
if result.isError():
    print(f"✗ Error reading coils: {result}")
else:
    print(f"✓ GPIO state: {result.bits[0]} (should be True)")

# Turn GPIO OFF
print("Writing coil 0 = False...")
result = client.write_coil(0, False, unit=1)
if result.isError():
    print(f"✗ Error writing coil: {result}")
else:
    print("✓ GPIO turned OFF")

time.sleep(1)

# Read GPIO state - should be False
print("Reading coil 0 after turning OFF...")
result = client.read_coils(0, 1, unit=1)
if result.isError():
    print(f"✗ Error reading coils: {result}")
else:
    print(f"✓ GPIO state: {result.bits[0]} (should be False)")

client.close()
