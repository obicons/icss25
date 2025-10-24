#!/usr/bin/env python3
"""
Modbus Performance Test
Tests throughput and latency by performing 1000 iterations of:
1. Read input register at address 0 of 172.16.1.10 (d2)
2. Read input register at address 0 of 172.16.1.8 (d0)
3. Read input register at address 0 of 172.16.1.9 (d1)
4. Write 0 to coil at address 0 of 172.16.1.4 (v0)
5. Write 0 to coil at address 0 of 172.16.1.5 (v1)
6. Write 0 to coil at address 0 of 172.16.1.2 (p0)
7. Write 0 to coil at address 0 of 172.16.1.3 (p1)
"""

import time
import psutil
import threading
from pymodbus.client.sync import ModbusTcpClient
from pymodbus.exceptions import ModbusException

class CPUMonitor:
    """Monitor CPU usage during test execution"""
    
    def __init__(self):
        self.cpu_samples = []
        self.monitoring = False
        self.monitor_thread = None
    
    def start_monitoring(self):
        """Start CPU monitoring in background thread"""
        self.monitoring = True
        self.cpu_samples = []
        self.monitor_thread = threading.Thread(target=self._monitor_cpu)
        self.monitor_thread.daemon = True
        self.monitor_thread.start()
    
    def stop_monitoring(self):
        """Stop CPU monitoring and return average"""
        self.monitoring = False
        if self.monitor_thread:
            self.monitor_thread.join()
        
        if self.cpu_samples:
            return sum(self.cpu_samples) / len(self.cpu_samples)
        return 0.0
    
    def _monitor_cpu(self):
        """Background thread function to sample CPU usage"""
        while self.monitoring:
            cpu_percent = psutil.cpu_percent(interval=0.1)
            self.cpu_samples.append(cpu_percent)

class ModbusPerformanceTest:
    """Performance test for Modbus operations"""
    
    def __init__(self):
        self.devices = {
            'd2': '172.16.1.10',  # distance sensor 2
            'd0': '172.16.1.8',   # distance sensor 0
            'd1': '172.16.1.9',   # distance sensor 1
            'v0': '172.16.1.4',   # valve 0
            'v1': '172.16.1.5',   # valve 1
            'p0': '172.16.1.2',   # pump 0
            'p1': '172.16.1.3',   # pump 1
        }
        self.clients = {}
        self.latencies = []
        self.cpu_monitor = CPUMonitor()
    
    def connect_to_devices(self):
        """Establish connections to all devices"""
        print("Connecting to devices...")
        
        for device_name, ip_address in self.devices.items():
            try:
                client = ModbusTcpClient(host=ip_address, port=502, timeout=5)
                if client.connect():
                    self.clients[device_name] = client
                    print(f"  ✓ Connected to {device_name} at {ip_address}")
                else:
                    print(f"  ✗ Failed to connect to {device_name} at {ip_address}")
                    return False
            except Exception as e:
                print(f"  ✗ Error connecting to {device_name} at {ip_address}: {e}")
                return False
        
        print(f"Successfully connected to {len(self.clients)}/7 devices\n")
        return len(self.clients) == 7
    
    def disconnect_from_devices(self):
        """Close all device connections"""
        for device_name, client in self.clients.items():
            try:
                client.close()
            except:
                pass
        self.clients.clear()
    
    def perform_single_cycle(self):
        """Perform one complete cycle of operations"""
        cycle_start = time.time()
        operations_count = 0
        
        try:
            # 1. Read input register at address 0 of d2 (172.16.1.10)
            start_time = time.time()
            response = self.clients['d2'].read_input_registers(0, 1, unit=1)
            if response.isError():
                print(f"Error reading d2: {response}")
                return False, 0
            self.latencies.append((time.time() - start_time) * 1000)
            operations_count += 1
            
            # 2. Read input register at address 0 of d0 (172.16.1.8)
            start_time = time.time()
            response = self.clients['d0'].read_input_registers(0, 1, unit=1)
            if response.isError():
                print(f"Error reading d0: {response}")
                return False, 0
            self.latencies.append((time.time() - start_time) * 1000)
            operations_count += 1
            
            # 3. Read input register at address 0 of d1 (172.16.1.9)
            start_time = time.time()
            response = self.clients['d1'].read_input_registers(0, 1, unit=1)
            if response.isError():
                print(f"Error reading d1: {response}")
                return False, 0
            self.latencies.append((time.time() - start_time) * 1000)
            operations_count += 1
            
            # 4. Write 0 to coil at address 0 of v0 (172.16.1.4)
            start_time = time.time()
            response = self.clients['v0'].write_coil(0, False, unit=1)
            if response.isError():
                print(f"Error writing to v0: {response}")
                return False, 0
            self.latencies.append((time.time() - start_time) * 1000)
            operations_count += 1
            
            # 5. Write 0 to coil at address 0 of v1 (172.16.1.5)
            start_time = time.time()
            response = self.clients['v1'].write_coil(0, False, unit=1)
            if response.isError():
                print(f"Error writing to v1: {response}")
                return False, 0
            self.latencies.append((time.time() - start_time) * 1000)
            operations_count += 1
            
            # 6. Write 0 to coil at address 0 of p0 (172.16.1.2)
            start_time = time.time()
            response = self.clients['p0'].write_coil(0, False, unit=1)
            if response.isError():
                print(f"Error writing to p0: {response}")
                return False, 0
            self.latencies.append((time.time() - start_time) * 1000)
            operations_count += 1
            
            # 7. Write 0 to coil at address 0 of p1 (172.16.1.3)
            start_time = time.time()
            response = self.clients['p1'].write_coil(0, False, unit=1)
            if response.isError():
                print(f"Error writing to p1: {response}")
                return False, 0
            self.latencies.append((time.time() - start_time) * 1000)
            operations_count += 1
            
            return True, operations_count
            
        except Exception as e:
            print(f"Exception during cycle: {e}")
            return False, operations_count
    
    def run_performance_test(self, iterations=1000):
        """Run the complete performance test"""
        print(f"Starting performance test with {iterations} iterations...")
        print("Operations per cycle: 7 (3 reads + 4 writes)")
        print("=" * 60)
        
        # Start CPU monitoring
        self.cpu_monitor.start_monitoring()
        
        # Start timing
        start_time = time.time()
        total_operations = 0
        successful_cycles = 0
        
        # Progress tracking
        progress_interval = max(1, iterations // 20)  # Show progress every 5%
        
        for i in range(iterations):
            success, ops_count = self.perform_single_cycle()
            
            if success:
                successful_cycles += 1
                total_operations += ops_count
            else:
                print(f"Cycle {i+1} failed!")
                break
            
            # Show progress
            if (i + 1) % progress_interval == 0:
                progress = ((i + 1) / iterations) * 100
                print(f"Progress: {progress:.1f}% ({i+1}/{iterations} cycles)")
        
        # Stop timing and CPU monitoring
        end_time = time.time()
        avg_cpu_usage = self.cpu_monitor.stop_monitoring()
        
        # Calculate metrics
        total_time = end_time - start_time
        
        if total_operations > 0:
            throughput = total_operations / total_time
            avg_latency = sum(self.latencies) / len(self.latencies)
            min_latency = min(self.latencies)
            max_latency = max(self.latencies)
        else:
            throughput = 0
            avg_latency = 0
            min_latency = 0
            max_latency = 0
        
        # Print results
        print("\n" + "=" * 60)
        print("PERFORMANCE TEST RESULTS")
        print("=" * 60)
        print(f"Test Duration:        {total_time:.2f} seconds")
        print(f"Successful Cycles:    {successful_cycles}/{iterations}")
        print(f"Total Operations:     {total_operations}")
        print(f"Throughput:           {throughput:.2f} messages/second")
        print(f"Average Latency:      {avg_latency:.2f} ms")
        print(f"Min Latency:          {min_latency:.2f} ms")
        print(f"Max Latency:          {max_latency:.2f} ms")
        print(f"Average CPU Usage:    {avg_cpu_usage:.1f}%")
        print("=" * 60)
        
        return {
            'total_time': total_time,
            'successful_cycles': successful_cycles,
            'total_operations': total_operations,
            'throughput': throughput,
            'avg_latency': avg_latency,
            'min_latency': min_latency,
            'max_latency': max_latency,
            'cpu_usage': avg_cpu_usage
        }

def main():
    """Main function"""
    test = ModbusPerformanceTest()
    
    try:
        # Connect to devices
        if not test.connect_to_devices():
            print("Failed to connect to all devices. Exiting.")
            return
        
        # Run the performance test
        results = test.run_performance_test(1000)
        
        # Summary
        print(f"\nSUMMARY:")
        print(f"Throughput: {results['throughput']:.2f} messages/sec")
        print(f"Latency: {results['avg_latency']:.2f} ms")
        print(f"CPU Usage: {results['cpu_usage']:.1f}%")
        
    except KeyboardInterrupt:
        print("\nTest interrupted by user")
    except Exception as e:
        print(f"Test failed with error: {e}")
        import traceback
        traceback.print_exc()
    finally:
        # Always disconnect
        test.disconnect_from_devices()
        print("Disconnected from all devices")

if __name__ == "__main__":
    main()
