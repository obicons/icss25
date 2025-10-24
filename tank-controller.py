#!/usr/bin/env python3
"""
Water Tank Control System using Modbus
Transfers water from tanks 0 and 1 to mixing tank based on recipe.txt
"""

import time
from pymodbus.client.sync import ModbusTcpClient
from pymodbus.exceptions import ModbusException
import sys
import os
import socket

# Monkey-patch the ModbusTcpClient to bind to source address
original_connect = ModbusTcpClient.connect

def connect_with_source(self):
    """Modified connect that binds to source address first"""
    if self.socket:
        return True
    try:
        self.socket = socket.socket(socket.AF_INET, socket.SOCK_STREAM)
        self.socket.settimeout(self.timeout)
        
        # Bind to source address if we have one
        if hasattr(self, 'source_address') and self.source_address:
            self.socket.bind((self.source_address, 0))
            print(f"    Bound to source address {self.source_address}")
        
        self.socket.connect((self.host, self.port))
        return True
    except socket.error as msg:
        print(f"    Connection to ({self.host}, {self.port}) failed: {msg}")
        self.close()
    return False

# Apply the monkey patch
ModbusTcpClient.connect = connect_with_source

class WaterTankController:
    def __init__(self):
        # Device network addresses
        self.devices = {
            'p0': '172.16.1.2',   # Pump 0
            'p1': '172.16.1.3',   # Pump 1
            'v0': '172.16.1.4',   # Valve 0
            'v1': '172.16.1.5',   # Valve 1
            'd0': '172.16.1.8',   # Distance Sensor 0
            'd1': '172.16.1.9',   # Distance Sensor 1
            'd2': '172.16.1.10'   # Distance Sensor 2 (mixing tank)
        }
        
        # Modbus clients for each device
        self.clients = {}
        
        # Rolling history for sensor readings (last 3 readings per sensor)
        self.sensor_history = {
            'd0': [],
            'd1': [],
            'd2': []
        }
        
        # Track current actuator states to only print changes
        self.actuator_states = {
            'v0': None,
            'v1': None, 
            'p0': None,
            'p1': None
        }
        
    def connect_devices(self):
        """Establish Modbus TCP connections to all devices"""
        print("Connecting to Modbus devices...")
        
        for device, address in self.devices.items():
            try:
                # Create client with source address like your working script
                client = ModbusTcpClient(
                    address, 
                    port=502,
                    timeout=5.0,
                    retries=3,
                    retry_on_empty=True,
                    close_comm_on_error=False
                )
                # Add source address attribute for binding
                client.source_address = '172.16.0.1'
                
                if client.connect():
                    self.clients[device] = client
                    print(f"✓ Connected to {device} at {address} from 172.16.0.1")
                else:
                    print(f"✗ Failed to connect to {device} at {address}")
                    return False
            except Exception as e:
                print(f"✗ Error connecting to {device}: {e}")
                return False
                
        return True
    
    def disconnect_devices(self):
        """Close all Modbus connections"""
        print("Disconnecting from devices...")
        for device, client in self.clients.items():
            try:
                client.close()
                print(f"✓ Disconnected from {device}")
            except Exception as e:
                print(f"✗ Error disconnecting from {device}: {e}")
    
    def read_tank_volume(self, tank_num, use_history=True):
        """Read volume from distance sensor with rolling 3-reading average (in mL)"""
        device = f'd{tank_num}'
        
        # ALWAYS get a fresh reading from the sensor - no shortcuts
        volume = None
        try:
            result = self.clients[device].read_input_registers(0, 2, unit=1)
            if not result.isError():
                volume = result.registers[1]
            else:
                print(f"⚠ Warning: Modbus error from {device}: {result}")
                if use_history:
                    volume = self._get_historical_average(device)
                    print(f"  {device}: Using historical average = {volume}")
                return volume
        except Exception as e:
            print(f"⚠ Warning: Exception reading from {device}: {e}")
            if use_history:
                volume = self._get_historical_average(device)
                print(f"  {device}: Using historical average = {volume}")
            return volume
        
        # If we don't want history, return the raw reading
        if not use_history:
            print(f"  {device}: RAW (no history) = {volume}")
            return volume
            
        # Add the FRESH reading to rolling history
        # Make sure we maintain exactly 3 readings
        if device not in self.sensor_history:
            self.sensor_history[device] = []
            
        self.sensor_history[device].append(volume)
        
        # Keep only the last 3 readings
        while len(self.sensor_history[device]) > 3:
            self.sensor_history[device].pop(0)
        
        # Calculate average of available readings
        history = self.sensor_history[device]
        if len(history) == 0:
            print(f"  {device}: No history available!")
            return volume  # Return raw if no history
            
        # Simple average 
        average_volume = sum(history) / len(history)
        
        # Debug print to verify readings are changing
        print(f"  {device}: raw={volume}, history={history} (len={len(history)}), avg={average_volume:.1f}")
        
        return average_volume
    
    def control_loop_cycle(self, tank0_target, tank1_target, tank0_start, tank1_start, mixing_start):
        """Execute one control loop cycle: read all sensors, update all actuations"""
        # Read all sensors first
        tank0_volume = self.read_tank_volume(0)
        tank1_volume = self.read_tank_volume(1) 
        mixing_volume = self.read_tank_volume(2)
        
        if tank0_volume is None or tank1_volume is None or mixing_volume is None:
            print("⚠ Warning: Failed to read one or more sensors")
            return None, None, None
        
        # Calculate progress
        tank0_transferred = tank0_start - tank0_volume
        tank1_transferred = tank1_start - tank1_volume
        mixing_received = mixing_volume - mixing_start
        
        # Determine desired states for tank 0
        tank0_valve_desired = tank0_transferred < tank0_target
        tank0_pump_desired = tank0_transferred < tank0_target
        
        # Determine desired states for tank 1  
        tank1_valve_desired = tank1_transferred < tank1_target
        tank1_pump_desired = tank1_transferred < tank1_target
        
        # Send actuation commands
        self.control_valve(0, tank0_valve_desired)
        self.control_pump(0, tank0_pump_desired)
        self.control_valve(1, tank1_valve_desired)
        self.control_pump(1, tank1_pump_desired)
        
        return {
            'tank0_volume': tank0_volume,
            'tank1_volume': tank1_volume,
            'mixing_volume': mixing_volume,
            'tank0_transferred': tank0_transferred,
            'tank1_transferred': tank1_transferred,
            'mixing_received': mixing_received,
            'tank0_complete': tank0_transferred >= tank0_target,
            'tank1_complete': tank1_transferred >= tank1_target
        }
    
    def control_pump(self, pump_num, state):
        """Control pump (True = on, False = off) - only print if state changes"""
        device = f'p{pump_num}'
        state_key = f'p{pump_num}'
        
        # Only send command and print if state is different
        if self.actuator_states[state_key] != state:
            try:
                result = self.clients[device].write_coil(0, state, unit=1)
                
                # Handle response like your working script
                if result and hasattr(result, 'isError'):
                    if not result.isError():
                        action = "ON" if state else "OFF"
                        print(f"✓ Pump {pump_num} turned {action}")
                        self.actuator_states[state_key] = state
                        return True
                    elif "Unable to decode" in str(result):
                        action = "ON" if state else "OFF"
                        print(f"✓ Pump {pump_num} turned {action} (response decode warning)")
                        self.actuator_states[state_key] = state
                        return True
                    else:
                        print(f"✗ Error controlling {device}: {result}")
                        return False
                else:
                    # Assume success if we got here without exception
                    action = "ON" if state else "OFF"
                    print(f"✓ Pump {pump_num} turned {action}")
                    self.actuator_states[state_key] = state
                    return True
                    
            except Exception as e:
                if "Unable to decode" in str(e):
                    action = "ON" if state else "OFF"
                    print(f"✓ Pump {pump_num} turned {action} (response decode warning)")
                    self.actuator_states[state_key] = state
                    return True
                else:
                    print(f"✗ Exception controlling {device}: {e}")
                    return False
        
        # State unchanged - no command sent
        return True
    
    def control_valve(self, valve_num, state):
        """Control valve (True = open, False = closed) - only print if state changes"""
        device = f'v{valve_num}'
        state_key = f'v{valve_num}'
        
        # Only send command and print if state is different  
        if self.actuator_states[state_key] != state:
            try:
                result = self.clients[device].write_coil(0, state, unit=1)
                
                # Handle response like your working script
                if result and hasattr(result, 'isError'):
                    if not result.isError():
                        action = "OPENED" if state else "CLOSED"
                        print(f"✓ Valve {valve_num} {action}")
                        self.actuator_states[state_key] = state
                        return True
                    elif "Unable to decode" in str(result):
                        action = "OPENED" if state else "CLOSED"
                        print(f"✓ Valve {valve_num} {action} (response decode warning)")
                        self.actuator_states[state_key] = state
                        return True
                    else:
                        print(f"✗ Error controlling {device}: {result}")
                        return False
                else:
                    # Assume success if we got here without exception
                    action = "OPENED" if state else "CLOSED"
                    print(f"✓ Valve {valve_num} {action}")
                    self.actuator_states[state_key] = state
                    return True
                    
            except Exception as e:
                if "Unable to decode" in str(e):
                    action = "OPENED" if state else "CLOSED"
                    print(f"✓ Valve {valve_num} {action} (response decode warning)")
                    self.actuator_states[state_key] = state
                    return True
                else:
                    print(f"✗ Exception controlling {device}: {e}")
                    return False
        
        # State unchanged - no command sent
        return True
    
    def read_recipe(self, filename='recipe.txt'):
        """Read recipe from file"""
        try:
            if not os.path.exists(filename):
                print(f"✗ Recipe file '{filename}' not found")
                return None, None
                
            with open(filename, 'r') as f:
                lines = f.read().strip().split('\n')
                
            if len(lines) < 2:
                print("✗ Recipe file must contain at least 2 lines")
                return None, None
                
            tank0_volume = float(lines[0].strip())
            tank1_volume = float(lines[1].strip())
            
            print(f"Recipe loaded:")
            print(f"  Tank 0: {tank0_volume} mL")
            print(f"  Tank 1: {tank1_volume} mL")
            
            return tank0_volume, tank1_volume
            
        except ValueError as e:
            print(f"✗ Error parsing recipe file: {e}")
            return None, None
        except Exception as e:
            print(f"✗ Error reading recipe file: {e}")
            return None, None
    
    def check_tank_levels(self, required_volumes):
        """Check if tanks have sufficient liquid"""
        print("\nChecking tank levels...")
        
        for tank_num, required_vol in enumerate(required_volumes):
            if required_vol <= 0:
                continue  # Skip if no transfer required
                
            current_vol = self.read_tank_volume(tank_num)
            if current_vol is None:
                print(f"✗ Could not read tank {tank_num} level")
                return False
                
            print(f"Tank {tank_num}: {current_vol} mL available, {required_vol} mL required")
            
            if current_vol < required_vol:
                print(f"✗ Insufficient liquid in tank {tank_num}")
                return False
                
        return True
    
    def _get_historical_average(self, device):
        """Get average of historical readings when current reading fails"""
        history = self.sensor_history[device]
        if len(history) == 0:
            return None
        return sum(history) / len(history)
    
    def prime_sensor_history(self):
        """Collect 3 initial readings for each sensor to prime the averaging"""
        print("Priming sensor history with 3 readings each...")
        
        for i in range(3):
            print(f"  Collection round {i+1}/3:")
            
            # Read each sensor without using history (raw readings)
            for tank_num in [0, 1, 2]:
                volume = self.read_tank_volume(tank_num, use_history=False)
                if volume is not None:
                    device = f'd{tank_num}'
                    self.sensor_history[device].append(volume)
                    print(f"    {device}: {volume} mL")
                else:
                    print(f"    d{tank_num}: Failed to read")
            
            if i < 2:  # Don't sleep after last reading
                time.sleep(0.2)  # Small delay between collection rounds
        
        print("Sensor history primed. Starting with averaged readings...")
        
        # Show initial averages
        for tank_num in [0, 1, 2]:
            device = f'd{tank_num}'
            if self.sensor_history[device]:
                avg = sum(self.sensor_history[device]) / len(self.sensor_history[device])
                print(f"  {device} initial average: {avg:.1f} mL from {self.sensor_history[device]}")
    
    def transfer_both_tanks(self, tank0_volume, tank1_volume):
        """Transfer liquid from both tanks using coordinated control loop"""
        print(f"\n=== Transferring {tank0_volume} mL from tank 0, {tank1_volume} mL from tank 1 ===")
        
        # Prime sensor history with 3 readings each
        self.prime_sensor_history()
        
        # Get initial readings using the primed averages
        print("\nReading initial averaged sensor values...")
        tank0_start = self.read_tank_volume(0)
        tank1_start = self.read_tank_volume(1)
        mixing_start = self.read_tank_volume(2)
        
        if tank0_start is None or tank1_start is None or mixing_start is None:
            print("✗ Could not read initial sensor values")
            return False
            
        print(f"Initial volumes: Tank0={tank0_start:.1f} mL, Tank1={tank1_start:.1f} mL, Mixing={mixing_start:.1f} mL")
        
        # Control loop variables
        start_time = time.time()
        last_progress_time = time.time()
        cycle_count = 0
        flow_detected = {0: False, 1: False}
        
        print("Starting control loop (2 Hz - every 0.5 seconds)...")
        
        while True:
            cycle_start = time.time()
            cycle_count += 1
            
            # Execute one control cycle
            status = self.control_loop_cycle(tank0_volume, tank1_volume, tank0_start, tank1_start, mixing_start)
            if status is None:
                print("✗ Control loop failed")
                break
            
            # Check for flow detection (first few cycles)
            if not flow_detected[0] and status['tank0_transferred'] > 0:
                flow_detected[0] = True
                print(f"✓ Tank 0 flow detected at cycle {cycle_count}")
            if not flow_detected[1] and status['tank1_transferred'] > 0:
                flow_detected[1] = True 
                print(f"✓ Tank 1 flow detected at cycle {cycle_count}")
            
            # Progress reporting every 15 seconds
            current_time = time.time()
            if current_time - last_progress_time >= 15:
                elapsed_min = (current_time - start_time) / 60
                print(f"\n--- Progress Update (Cycle {cycle_count}, {elapsed_min:.1f} min) ---")
                print(f"Tank 0: {status['tank0_transferred']:.1f}/{tank0_volume} mL ({status['tank0_volume']:.1f} remaining)")
                print(f"Tank 1: {status['tank1_transferred']:.1f}/{tank1_volume} mL ({status['tank1_volume']:.1f} remaining)")
                print(f"Mixing: +{status['mixing_received']:.1f} mL (now {status['mixing_volume']:.1f} mL)")
                last_progress_time = current_time
            
            # Check completion
            if status['tank0_complete'] and status['tank1_complete']:
                print(f"\n✓ Both transfers complete at cycle {cycle_count}!")
                break
            elif status['tank0_complete']:
                print(f"✓ Tank 0 transfer complete ({status['tank0_transferred']:.1f} mL)")
            elif status['tank1_complete']:
                print(f"✓ Tank 1 transfer complete ({status['tank1_transferred']:.1f} mL)")
            
            # Safety timeout (10 minutes)
            if (current_time - start_time) > 600:
                print(f"\n⚠ Transfer timeout (10 minutes) at cycle {cycle_count}")
                print(f"Tank 0: {status['tank0_transferred']:.1f}/{tank0_volume} mL")
                print(f"Tank 1: {status['tank1_transferred']:.1f}/{tank1_volume} mL") 
                break
            
            # Maintain 2 Hz timing (0.5 second cycles)
            cycle_time = time.time() - cycle_start
            sleep_time = 0.5 - cycle_time
            if sleep_time > 0:
                time.sleep(sleep_time)
            elif cycle_time > 0.6:  # Warn if cycle is taking too long
                print(f"⚠ Cycle {cycle_count} took {cycle_time:.2f}s (should be 0.5s)")
        
        # Final shutdown - turn everything off
        print("\nShutting down all devices...")
        self.control_pump(0, False)
        self.control_pump(1, False)
        self.control_valve(0, False)
        self.control_valve(1, False)
        
        # Final status
        final_status = self.control_loop_cycle(tank0_volume, tank1_volume, tank0_start, tank1_start, mixing_start)
        if final_status:
            print(f"\n=== Final Transfer Summary ===")
            print(f"Tank 0: {final_status['tank0_transferred']:.1f} mL transferred")
            print(f"Tank 1: {final_status['tank1_transferred']:.1f} mL transferred") 
            print(f"Mixing tank: +{final_status['mixing_received']:.1f} mL received")
            print(f"Total cycles: {cycle_count}")
        
        return True
    
    def emergency_stop(self):
        """Emergency stop - turn off all pumps and close all valves"""
        print("\n!!! EMERGENCY STOP !!!")
        
        # Turn off pumps
        for i in range(2):
            try:
                self.control_pump(i, False)
            except:
                pass
        
        # Close valves
        for i in range(2):
            try:
                self.control_valve(i, False)
            except:
                pass
    
    def run(self):
        """Main control loop"""
        try:
            # Read recipe
            tank0_volume, tank1_volume = self.read_recipe()
            if tank0_volume is None or tank1_volume is None:
                return False
            
            # Connect to devices
            if not self.connect_devices():
                print("✗ Failed to connect to all devices")
                return False
            
            # Check tank levels
            if not self.check_tank_levels([tank0_volume, tank1_volume]):
                return False
            
            print("\n=== Starting liquid transfer ===")
            
            # Record initial mixing tank volume
            initial_mixing_volume = self.read_tank_volume(2)
            if initial_mixing_volume is not None:
                print(f"Initial mixing tank volume: {initial_mixing_volume} mL")
            
            # Transfer from both tanks using coordinated control loop
            if not self.transfer_both_tanks(tank0_volume, tank1_volume):
                print("✗ Failed to complete transfers")
                self.emergency_stop()
                return False
            
            # Final status
            final_mixing_volume = self.read_tank_volume(2)
            if final_mixing_volume is not None and initial_mixing_volume is not None:
                total_transferred = final_mixing_volume - initial_mixing_volume
                print(f"\n=== Transfer Complete ===")
                print(f"Total volume transferred to mixing tank: {total_transferred:.1f} mL")
                print(f"Final mixing tank volume: {final_mixing_volume} mL")
            
            print("✓ Recipe execution completed successfully!")
            return True
            
        except KeyboardInterrupt:
            print("\n⚠ Process interrupted by user")
            self.emergency_stop()
            return False
        except Exception as e:
            print(f"\n✗ Unexpected error: {e}")
            self.emergency_stop()
            return False
        finally:
            self.disconnect_devices()

def main():
    """Main entry point"""
    print("=== Water Tank Control System ===")
    print("Using pymodbus 2.5.3\n")
    
    controller = WaterTankController()
    success = controller.run()
    
    if success:
        print("\nSystem shutdown complete.")
        sys.exit(0)
    else:
        print("\nSystem shutdown with errors.")
        sys.exit(1)

if __name__ == "__main__":
    main()
