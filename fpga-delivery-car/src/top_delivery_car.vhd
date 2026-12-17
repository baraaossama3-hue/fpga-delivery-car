library IEEE;
use IEEE.STD_LOGIC_1164.ALL;

entity top_delivery_car is
    port (
        CLK        : in  std_logic;                     -- W5 (100 MHz)
        btnC       : in  std_logic;                     -- U18 (Reset)
        btnU       : in  std_logic;                     -- T18 (Start)
        btnD       : in  std_logic;                     -- U17 (Delivered)
        sw         : in  std_logic_vector(2 downto 0);  -- V17, V16, W16
        -- L298N Motor Driver (Pmod JA)
        ena        : out std_logic;                     -- JA1 (J1)
        in1        : out std_logic;                     -- JA2 (L2)
        in2        : out std_logic;                     -- JA3 (J2)
        in3        : out std_logic;                     -- JA4 (G2)
        in4        : out std_logic;                     -- JA7 (H1)
        enb        : out std_logic;                     -- JA8 (K2)
        -- Servo & Ultrasonic Sensors (Pmod JB)
        servo_pwm  : out std_logic;                     -- JB1 (A14)
        trig_front : out std_logic;                     -- JB2 (A16)
        echo_front : in  std_logic;                     -- JB3 (B15)
        trig_rear  : out std_logic;                     -- JB4 (B16)
        echo_rear  : in  std_logic;                     -- JB7 (A15)
        trig_box   : out std_logic;                     -- JB8 (A17)
        echo_box   : in  std_logic;                     -- JB9 (C15)
        -- Active Buzzer (Pmod JC)
        buzzer     : out std_logic;                     -- JC1 (K17)
        -- Onboard Status LEDs
        led        : out std_logic_vector(7 downto 0)
    );
end entity top_delivery_car;

architecture structural of top_delivery_car is
    signal start_pulse   : std_logic;
    signal deliv_pulse   : std_logic;
    signal motor_en      : std_logic;
    signal motor_dir     : std_logic;
    signal servo_open    : std_logic;
    signal st_moving_fwd : std_logic;
    signal st_pause_fwd  : std_logic;
    signal st_moving_ret : std_logic;
    signal st_pause_ret  : std_logic;
    signal st_wait_hand  : std_logic;
    signal st_alarm_3s   : std_logic;
    signal alarm_done    : std_logic;
    signal front_obs     : std_logic;
    signal rear_obs      : std_logic;
    signal hand_det      : std_logic;
    signal buzzer_i      : std_logic;
    signal state_code    : std_logic_vector(3 downto 0);
begin
    buzzer <= buzzer_i;

    -- Onboard LEDs for live state & sensor debugging
    led(3 downto 0) <= state_code;
    led(4)          <= front_obs;
    led(5)          <= rear_obs;
    led(6)          <= hand_det;
    led(7)          <= buzzer_i;

    u_deb_start : entity work.btn_debounce
        port map (
            clk       => clk,
            rst       => btnC,
            btn_in    => btnU,
            pulse_out => start_pulse
        );

    u_deb_deliv : entity work.btn_debounce
        port map (
            clk       => clk,
            rst       => btnC,
            btn_in    => btnD,
            pulse_out => deliv_pulse
        );

    u_fsm : entity work.delivery_fsm
        port map (
            clk           => clk,
            rst           => btnC,
            start_pulse   => start_pulse,
            deliv_pulse   => deliv_pulse,
            sw            => sw,
            front_obs     => front_obs,
            rear_obs      => rear_obs,
            hand_det      => hand_det,
            alarm_done    => alarm_done,
            motor_en      => motor_en,
            motor_dir     => motor_dir,
            servo_open    => servo_open,
            st_moving_fwd => st_moving_fwd,
            st_pause_fwd  => st_pause_fwd,
            st_moving_ret => st_moving_ret,
            st_pause_ret  => st_pause_ret,
            st_wait_hand  => st_wait_hand,
            st_alarm_3s   => st_alarm_3s,
            state_code    => state_code
        );

    u_motors : entity work.motor_driver
        port map (
            clk       => clk,
            rst       => btnC,
            motor_en  => motor_en,
            motor_dir => motor_dir,
            ena       => ena,
            enb       => enb,
            in1       => in1,
            in2       => in2,
            in3       => in3,
            in4       => in4
        );

    u_servo : entity work.Servo_Control
        port map (
            clk       => clk,
            reset     => btnC,
            lid_open  => servo_open,
            servo_pwm => servo_pwm
        );

    u_sensors_buzz : entity work.sensor_buzzer_top
        port map (
            clk           => clk,
            btnC          => btnC,
            st_moving_fwd => st_moving_fwd,
            st_pause_fwd  => st_pause_fwd,
            st_moving_ret => st_moving_ret,
            st_pause_ret  => st_pause_ret,
            st_wait_hand  => st_wait_hand,
            st_alarm_3s   => st_alarm_3s,
            alarm_done    => alarm_done,
            front_obs     => front_obs,
            rear_obs      => rear_obs,
            hand_det      => hand_det,
            trig_front    => trig_front,
            echo_front    => echo_front,
            trig_rear     => trig_rear,
            echo_rear     => echo_rear,
            trig_box      => trig_box,
            echo_box      => echo_box,
            buzzer        => buzzer_i
        );
end architecture structural;