# ICSS 25 Experiments
These experiments show datum working with modbus, a common industrial control system protocol.

They were performed on a Raspberry Pi 5 running 64-bit RaspberryPi OS 6.12.34.

## Hardware Description:
| Name | Description       | GPIO Pin                | Network Address |
|------|-------------------|-------------------------|-----------------|
| p0   | Pump 0            | 4                       | 172.16.0.2      |
| p1   | Pump 1            | 17                      | 172.16.0.3      |
| v0   | Valve 0           | 27                      | 172.16.0.4      |
| v1   | Valve 1           | 22                      | 172.16.0.5      |
| d0   | Distance Sensor 0 | 14 (trigger), 15 (echo) | 172.16.0.8      |
| d1   | Distance Sensor 1 | 11 (trigger), 0 (echo)  | 172.16.0.9      |
| d2   | Distance Sensor 2 | 10 (trigger), 9 (echo)  | 172.16.0.10     |

## Modbus Network
| Name | Network Address | Modbus Operations                                  |
|------|-----------------|----------------------------------------------------|
| p0   | 172.16.0.2      | Write coil @ address 0 (turn on/off)               |
| p1   | 172.16.0.3      | Write coil @ address 0 (turn on/off)               |
| v0   | 172.16.0.4      | Write coil @ address 0 (turn on/off)               |
| v1   | 172.16.0.5      | Write coil @ address 0 (turn on/off)               |
| d0   | 172.16.0.8      | Read input register @ address 0 (return volume mL) |
| d1   | 172.16.0.9      | Read input register @ address 0 (return volume mL) |
| d2   | 172.16.0.10     | Read input register @ address 0 (return volume mL) |



## Installation
A python virtual environment is recommended. This was evaluated using Python 3.11.2.

Create a virtual environment:
```sh
$ python3 -m venv .venv
$ source .venv/bin/activate
```

Then install dependencies:
```sh
pip install -r requirements.txt
```

## Usage

### Provisioning Network Infrastructure
Each time the system boots, we need to create virtual network interfaces.
Do this by running this command:
```sh
sudo ./init-modbus-network.sh up
```

### Starting/Stopping Slaves
Start:
```sh
❯ ./start-modbus-slaves.sh start
Starting Modbus GPIO slaves...
Starting p0 (GPIO 4) on 172.16.0.2:502...
  Started p0 with PID 15560
  Logs: /home/m/src/Datum/icss25-experiments/logs/modbus-p0.log
Starting p1 (GPIO 17) on 172.16.0.3:502...
  Started p1 with PID 15568
  Logs: /home/m/src/Datum/icss25-experiments/logs/modbus-p1.log
Starting v0 (GPIO 27) on 172.16.0.4:502...
  Started v0 with PID 15576
  Logs: /home/m/src/Datum/icss25-experiments/logs/modbus-v0.log
Starting v1 (GPIO 22) on 172.16.0.5:502...
  Started v1 with PID 15584
  Logs: /home/m/src/Datum/icss25-experiments/logs/modbus-v1.log

All Modbus slaves started successfully!
Device mapping:
  p0: 172.16.0.2:502 (GPIO 4, coil address 1)
  p1: 172.16.0.3:502 (GPIO 17, coil address 1)
  v0: 172.16.0.4:502 (GPIO 27, coil address 1)
  v1: 172.16.0.5:502 (GPIO 22, coil address 1)

To stop all slaves: ./start-modbus-slaves.sh stop
To check status: ./start-modbus-slaves.sh status
```

Stop:
```sh
❯ ./start-modbus-slaves.sh stop
Stopping Modbus GPIO slaves...
Stopping p0 (PID 15560)...
Stopping p1 (PID 15568)...
Stopping v0 (PID 15576)...
Stopping v1 (PID 15584)...
All slaves stopped.
```

### Testing
```
# Turn on a pump.
❯ python3 pump-control-test.py p0
# Turn off a pump.
❯ python3 pump-control-test.py p0-off
```

### Simulating Realistic Network Conditions
Run this command to add latency/jitter that you would expect to see in an ICS environment:
```
sudo tc qdisc add dev lo root netem delay 3ms 1ms
```
