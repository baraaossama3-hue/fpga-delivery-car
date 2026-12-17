# FPGA Automated Delivery Car

A car controlled entirely by digital logic in VHDL on a Digilent Basys 3 FPGA. It carries a parcel 0.25, 0.50 or 1.00 m in a straight line, then reverses back to its starting point.

<img src="media/car.jpg" alt="Delivery car with its lid open and a can inside" width="420">

## Demo
- [Demo 1: full delivery trip](media/demo1.mp4)
- [Demo 2: another test run](media/demo2.mp4)

| Front | Side | Back |
|---|---|---|
| <img src="media/front.jpg" alt="Front view" width="250"> | <img src="media/side.jpg" alt="Side view" width="250"> | <img src="media/back.jpg" alt="Back view" width="250"> |

The front view shows the Basys 3 board and front sensor. The back view shows the hand sensor on the box, the rear sensor, the breadboard and the L298N motor driver.

## Features
- 11-state Moore finite state machine
- Three selectable distances
- Pauses for obstacles within 30 cm, then finishes the remaining distance
- Opens the lid when a hand is detected at the destination
- Arrival and obstacle buzzer alarms
- Current state and sensor status shown on the LEDs

## Hardware
- Digilent Basys 3 (Artix-7)
- L298N motor driver and 4 DC motors
- 3 HC-SR04 ultrasonic sensors (front, rear, and one on the back of the box for hand detection)
- Lid servo and active buzzer

> The HC-SR04 echo output is 5 V. Use a voltage divider before connecting it to the 3.3 V FPGA pins.

## How to use
1. Turn on **one** switch: SW0 = 0.25 m, SW1 = 0.50 m, SW2 = 1.00 m.
2. Press **BTNU** to start.
3. When the arrival buzzer stops, hold a hand in front of the sensor on the back of the box to open the lid.
4. Press **BTND** to send the car home.

**BTNC** resets the system. It does not drive the car home.

## Modules
| File | Purpose |
|---|---|
| `top_delivery_car` | Connects all modules to the board pins |
| `delivery_fsm` | Controls the trip |
| `motor_driver` | Motor PWM and direction |
| `Servo_Control` | Lid servo pulses |
| `sensor_buzzer_top` | Groups the sensors and buzzer |
| `trig_scheduler` | Triggers the sensors in turn |
| `echo_meter` | Measures echoes and confirms detections |
| `buzzer_ctrl` | Arrival and obstacle alarms |
| `btn_debounce` | Cleans the button signals |

## Wiring
| Signal | Basys 3 | Signal | Basys 3 |
|---|---|---|---|
| `ena` | JA1 | `servo_pwm` | JB1 |
| `in1` | JA2 | `trig_front` / `echo_front` | JB2 / JB3 |
| `in2` | JA3 | `trig_rear` / `echo_rear` | JB4 / JB7 |
| `in3` | JA4 | `trig_box` / `echo_box` | JB8 / JB9 |
| `in4` | JA7 | `buzzer` | JC1 |
| `enb` | JA8 | | |

## Build in Vivado
1. Create an RTL project for the Basys 3 (`xc7a35tcpg236-1`).
2. Add `src/` as design sources, `sim/` as simulation sources and `constraints/` as constraints.
3. Set `top_delivery_car` as the top module.
4. Generate the bitstream and program the board.

## Simulation
Set `tb_top_delivery_car` as the simulation top and choose **Run All**. It covers several seconds of real operation, so it can take a long time. The testbench ends on purpose with `severity failure` after printing "ALL TESTS PASSED SUCCESSFULLY!".

## Limitations
- Distance is estimated from driving time, so battery level, load and floor surface affect accuracy.
- Wheel encoders would be a natural improvement.

## Team
- [Baraa Ossama]
- [Abdullah fathy]
- [eyad loay]
- [Abdelrahman osama]
- [alei wael]
- [saif]
- [hussien ismael]

Built for [Digital System Design] at [German University in Cairo (GUC) ].
