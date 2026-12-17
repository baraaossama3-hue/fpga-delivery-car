library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity tb_top_delivery_car is
end entity tb_top_delivery_car;

architecture sim of tb_top_delivery_car is

    component top_delivery_car is
        port (
            CLK        : in  std_logic;
            btnC       : in  std_logic;
            btnU       : in  std_logic;
            btnD       : in  std_logic;
            sw         : in  std_logic_vector(2 downto 0);
            ena        : out std_logic;
            in1        : out std_logic;
            in2        : out std_logic;
            in3        : out std_logic;
            in4        : out std_logic;
            enb        : out std_logic;
            servo_pwm  : out std_logic;
            trig_front : out std_logic;
            echo_front : in  std_logic;
            trig_rear  : out std_logic;
            echo_rear  : in  std_logic;
            trig_box   : out std_logic;
            echo_box   : in  std_logic;
            buzzer     : out std_logic;
            led        : out std_logic_vector(7 downto 0)
        );
    end component;

    constant CLK_PERIOD : time := 10 ns; -- 100 MHz

    -- UUT inputs
    signal CLK        : std_logic := '0';
    signal btnC       : std_logic := '0';
    signal btnU       : std_logic := '0';
    signal btnD       : std_logic := '0';
    signal sw         : std_logic_vector(2 downto 0) := "000";
    signal echo_front : std_logic := '0';
    signal echo_rear  : std_logic := '0';
    signal echo_box   : std_logic := '0';

    -- UUT outputs
    signal ena        : std_logic;
    signal in1        : std_logic;
    signal in2        : std_logic;
    signal in3        : std_logic;
    signal in4        : std_logic;
    signal enb        : std_logic;
    signal servo_pwm  : std_logic;
    signal trig_front : std_logic;
    signal trig_rear  : std_logic;
    signal trig_box   : std_logic;
    signal buzzer     : std_logic;
    signal led        : std_logic_vector(7 downto 0);

    -- Simulated HC-SR04 echo durations (30 cm threshold = 1,740 us)
    -- 2,200 us (~38 cm) = clear path | 1,400 us (~24 cm) & 870 us (~15 cm) = detected
    signal front_echo_dur : time := 2200 us;
    signal rear_echo_dur  : time := 2200 us;
    signal box_echo_dur   : time := 2200 us;

begin

    -- Instantiate Unit Under Test
    uut: top_delivery_car
        port map (
            CLK        => CLK,
            btnC       => btnC,
            btnU       => btnU,
            btnD       => btnD,
            sw         => sw,
            ena        => ena,
            in1        => in1,
            in2        => in2,
            in3        => in3,
            in4        => in4,
            enb        => enb,
            servo_pwm  => servo_pwm,
            trig_front => trig_front,
            echo_front => echo_front,
            trig_rear  => trig_rear,
            echo_rear  => echo_rear,
            trig_box   => trig_box,
            echo_box   => echo_box,
            buzzer     => buzzer,
            led        => led
        );

    -- 100 MHz system clock
    clk_gen: process
    begin
        CLK <= '0';
        wait for CLK_PERIOD / 2;
        CLK <= '1';
        wait for CLK_PERIOD / 2;
    end process;

    -- Behavioral HC-SR04 Echo Responder: Front Sensor
    front_sensor_sim: process
    begin
        wait until rising_edge(trig_front);
        wait until falling_edge(trig_front);
        wait for 450 us;
        echo_front <= '1';
        wait for front_echo_dur;
        echo_front <= '0';
    end process;

    -- Behavioral HC-SR04 Echo Responder: Rear Sensor
    rear_sensor_sim: process
    begin
        wait until rising_edge(trig_rear);
        wait until falling_edge(trig_rear);
        wait for 450 us;
        echo_rear <= '1';
        wait for rear_echo_dur;
        echo_rear <= '0';
    end process;

    -- Behavioral HC-SR04 Echo Responder: Box (Hand) Sensor
    box_sensor_sim: process
    begin
        wait until rising_edge(trig_box);
        wait until falling_edge(trig_box);
        wait for 450 us;
        echo_box <= '1';
        wait for box_echo_dur;
        echo_box <= '0';
    end process;

    -- Main Verification Stimulus
    stim_proc: process
        -- Race-free state waiter: handles transitions that already occurred during button debounce
        procedure wait_state(
            constant target_state : in std_logic_vector(3 downto 0);
            constant max_wait     : in time;
            constant stage_name   : in string
        ) is
        begin
            if led(3 downto 0) /= target_state then
                wait until led(3 downto 0) = target_state for max_wait;
            end if;
            assert led(3 downto 0) = target_state
                report "TIMEOUT waiting for " & stage_name &
                       " (stuck at state " & integer'image(to_integer(unsigned(led(3 downto 0)))) & ")"
                severity failure;
        end procedure;

        procedure check_servo_pulse(
            constant expected_pw : in time;
            constant stage_name  : in string
        ) is
            variable t_rise : time;
            variable pw     : time;
        begin
            wait until rising_edge(servo_pwm) for 25 ms;
            t_rise := now;
            wait until falling_edge(servo_pwm) for 5 ms;
            pw := now - t_rise;
            assert abs(pw - expected_pw) <= 2 us
                report "Servo PWM mismatch at " & stage_name &
                       ": expected " & time'image(expected_pw) &
                       ", got " & time'image(pw)
                severity error;
        end procedure;
    begin
        -- 1. Global Reset
        btnC <= '1';
        wait for 100 ns;
        btnC <= '0';
        wait for 1 ms;

        assert led(3 downto 0) = "0000"
            report "Expected S0_IDLE (0000) after reset" severity failure;
        check_servo_pulse(900 us, "S0_IDLE Open (Option B)");

        --------------------------------------------------------------------
        -- TEST 1: Complete 0.25 m Delivery Cycle + 30 cm Hand Detection
        --------------------------------------------------------------------
        sw <= "001"; -- Select 0.25 m
        wait for 25 ms;

        -- Start run (btnU debounced > 20 ms)
        btnU <= '1';
        wait for 25 ms;
        btnU <= '0';

        -- S1_CLOSING_START (0001) -> verify Option B close pulse (1,750 us)
        wait_state("0001", 2 sec, "S1_CLOSING_START");
        wait for 40 ms;
        check_servo_pulse(1750 us, "S1_CLOSING_START Close (Option B)");

        -- S2_MOVING_FWD (0010) -> ~426.7 ms forward drive
        wait_state("0010", 2 sec, "S2_MOVING_FWD");
        wait for 1 ms;
        assert (in1 = '1' and in2 = '0' and in3 = '1' and in4 = '0')
            report "Motors did not drive forward in S2_MOVING_FWD" severity error;

        -- S4_ALARM_3S (0100) -> 3.0 s arrival buzzer
        wait_state("0100", 2 sec, "S4_ALARM_3S");
        wait for 1 ms;
        assert (buzzer = '1' and led(7) = '1')
            report "Buzzer and LD7 should be ON in S4_ALARM_3S" severity error;

        -- S5_WAIT_HAND (0101) -> buzzer turns off after 3.0 s
        wait_state("0101", 4 sec, "S5_WAIT_HAND");
        wait for 1 ms;
        assert (buzzer = '0' and led(7) = '0')
            report "Buzzer and LD7 should turn OFF in S5_WAIT_HAND" severity error;

        -- Wave hand at ~24 cm (1,400 us < 1,740 us 30 cm threshold)
        box_echo_dur <= 1400 us;
        wait_state("0110", 2 sec, "S6_OPENING_DEST");
        assert led(6) = '1'
            report "LD6 should be ON when hand is within 30 cm" severity error;
        check_servo_pulse(900 us, "S6_OPENING_DEST Open (Option B)");

        -- Remove hand (> 30 cm) and press Delivered (btnD)
        box_echo_dur <= 2200 us;
        wait for 70 ms;
        assert led(6) = '0'
            report "LD6 should turn OFF when hand moves past 30 cm" severity error;

        btnD <= '1';
        wait for 25 ms;
        btnD <= '0';

        -- S7_CLOSING_RET (0111) -> S8_MOVING_RET (1000, ~412.0 ms return drive)
        wait_state("0111", 2 sec, "S7_CLOSING_RET");
        wait_state("1000", 2 sec, "S8_MOVING_RET");
        wait for 1 ms;
        assert (in1 = '0' and in2 = '1' and in3 = '0' and in4 = '1')
            report "Motors did not drive in reverse in S8_MOVING_RET" severity error;

        -- S10_OPENING_ORIGIN (1010) -> S0_IDLE (0000)
        wait_state("1010", 2 sec, "S10_OPENING_ORIGIN");
        wait_state("0000", 2 sec, "S0_IDLE (Return Complete)");
        report "TEST 1 PASSED: 0.25 m delivery cycle, Option B servo, and 30 cm hand detection verified."
            severity note;

        --------------------------------------------------------------------
        -- TEST 2: Front Obstacle Pause (< 30 cm) & 3.0 s Buzzer Cap
        --------------------------------------------------------------------
        wait for 50 ms;
        btnU <= '1';
        wait for 25 ms;
        btnU <= '0';

        wait_state("0010", 2 sec, "Test 2 S2_MOVING_FWD");
        wait for 150 ms; -- Inject obstacle before 426.7 ms drive completes

        -- Place front obstacle at ~15 cm (870 us < 1,740 us)
        front_echo_dur <= 870 us;
        wait_state("0011", 2 sec, "S3_PAUSE_FWD");
        wait for 1 ms;
        assert (led(4) = '1' and buzzer = '1' and led(7) = '1')
            report "Expected LD4, buzzer, and LD7 ON in S3_PAUSE_FWD" severity error;
        assert (in1 = '0' and in2 = '0' and in3 = '0' and in4 = '0')
            report "Motors did not stop during S3_PAUSE_FWD" severity error;

        -- Hold obstacle for 3.15 s to confirm buzzer caps at 3.0 s while pause persists
        wait for 3150 ms;
        assert (buzzer = '0' and led(7) = '0' and led(4) = '1' and led(3 downto 0) = "0011")
            report "Buzzer should stop after 3.0 s while S3_PAUSE_FWD holds" severity error;

        -- Clear obstacle (> 30 cm) and verify car resumes forward motion
        front_echo_dur <= 2200 us;
        wait_state("0010", 2 sec, "Resume S2_MOVING_FWD");
        wait for 1 ms;
        assert (in1 = '1' and in2 = '0' and in3 = '1' and in4 = '0')
            report "Motors did not resume forward motion after obstacle cleared" severity error;

        report "ALL TESTS PASSED SUCCESSFULLY!" severity failure;
        wait;
    end process;

end architecture sim;