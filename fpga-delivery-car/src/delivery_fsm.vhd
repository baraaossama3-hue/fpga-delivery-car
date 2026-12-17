library IEEE;
use IEEE.STD_LOGIC_1164.ALL;

entity delivery_fsm is
    generic (
        T_1S_CYCLES      : natural := 100_000_000;  -- 1.00 s @ 100 MHz
        FWD_025M_CYCLES  : natural := 42_666_667;  -- 0.25 m loaded
        RET_025M_CYCLES  : natural := 41_200_000;  -- 0.25 m unloaded
        FWD_050M_CYCLES  : natural := 85_333_333;  -- 0.50 m loaded
        RET_050M_CYCLES  : natural := 82_400_000;  -- 0.50 m unloaded
        FWD_100M_CYCLES  : natural := 171_000_000;  -- 1.00 m loaded
        RET_100M_CYCLES  : natural := 165_000_000   -- 1.00 m unloaded
    );
    port (
        clk           : in  std_logic;
        rst           : in  std_logic;
        start_pulse   : in  std_logic;
        deliv_pulse   : in  std_logic;
        sw            : in  std_logic_vector(2 downto 0);
        front_obs     : in  std_logic;
        rear_obs      : in  std_logic;
        hand_det      : in  std_logic;
        alarm_done    : in  std_logic;
        -- Actuator outputs (Pure Moore)
        motor_en      : out std_logic;
        motor_dir     : out std_logic;
        servo_open    : out std_logic;
        -- State flags for sensor_buzzer_top
        st_moving_fwd : out std_logic;
        st_pause_fwd  : out std_logic;
        st_moving_ret : out std_logic;
        st_pause_ret  : out std_logic;
        st_wait_hand  : out std_logic;
        st_alarm_3s   : out std_logic;
        -- Debug state code S[3:0]
        state_code    : out std_logic_vector(3 downto 0)
    );
end entity delivery_fsm;

architecture behavioral of delivery_fsm is
    type state_t is (
        S0_IDLE,
        S1_CLOSING_START,
        S2_MOVING_FWD,
        S3_PAUSE_FWD,
        S4_ALARM_3S,
        S5_WAIT_HAND,
        S6_OPENING_DEST,
        S7_CLOSING_RET,
        S8_MOVING_RET,
        S9_PAUSE_RET,
        S10_OPENING_ORIGIN
    );

    signal state      : state_t := S0_IDLE;
    signal timer_cnt  : natural range 0 to T_1S_CYCLES := 0;
    signal travel_cnt : natural range 0 to FWD_100M_CYCLES := 0;
    signal target_fwd : natural range 0 to FWD_100M_CYCLES := FWD_025M_CYCLES;
    signal target_ret : natural range 0 to FWD_100M_CYCLES := RET_025M_CYCLES;
    signal valid_sel  : std_logic;
begin
    -- Valid when exactly one distance switch is selected
    valid_sel <= '1' when (sw = "001" or sw = "010" or sw = "100") else '0';

    -- Sequential state transitions and datapath counters
    process(clk)
    begin
        if rising_edge(clk) then
            if rst = '1' then
                state      <= S0_IDLE;
                timer_cnt  <= 0;
                travel_cnt <= 0;
                target_fwd <= FWD_025M_CYCLES;
                target_ret <= RET_025M_CYCLES;
            else
                case state is
                    when S0_IDLE =>
                        timer_cnt  <= 0;
                        travel_cnt <= 0;
                        if start_pulse = '1' and valid_sel = '1' then
                            case sw is
                                when "001" =>
                                    target_fwd <= FWD_025M_CYCLES;
                                    target_ret <= RET_025M_CYCLES;
                                when "010" =>
                                    target_fwd <= FWD_050M_CYCLES;
                                    target_ret <= RET_050M_CYCLES;
                                when others =>
                                    target_fwd <= FWD_100M_CYCLES;
                                    target_ret <= RET_100M_CYCLES;
                            end case;
                            state <= S1_CLOSING_START;
                        end if;

                    when S1_CLOSING_START =>
                        if timer_cnt >= T_1S_CYCLES - 1 then
                            timer_cnt  <= 0;
                            travel_cnt <= 0;
                            state      <= S2_MOVING_FWD;
                        else
                            timer_cnt <= timer_cnt + 1;
                        end if;

                    when S2_MOVING_FWD =>
                        if front_obs = '1' then
                            state <= S3_PAUSE_FWD;
                        elsif travel_cnt >= target_fwd - 1 then
                            timer_cnt <= 0;
                            state     <= S4_ALARM_3S;
                        else
                            travel_cnt <= travel_cnt + 1;
                        end if;

                    when S3_PAUSE_FWD =>
                        -- Hold travel_cnt while paused
                        if front_obs = '0' then
                            state <= S2_MOVING_FWD;
                        end if;

                    when S4_ALARM_3S =>
                        if alarm_done = '1' then
                            state <= S5_WAIT_HAND;
                        end if;

                    when S5_WAIT_HAND =>
                        if hand_det = '1' then
                            state <= S6_OPENING_DEST;
                        end if;

                    when S6_OPENING_DEST =>
                        if deliv_pulse = '1' then
                            timer_cnt <= 0;
                            state     <= S7_CLOSING_RET;
                        end if;

                    when S7_CLOSING_RET =>
                        if timer_cnt >= T_1S_CYCLES - 1 then
                            timer_cnt  <= 0;
                            travel_cnt <= 0;
                            state      <= S8_MOVING_RET;
                        else
                            timer_cnt <= timer_cnt + 1;
                        end if;

                    when S8_MOVING_RET =>
                        if rear_obs = '1' then
                            state <= S9_PAUSE_RET;
                        elsif travel_cnt >= target_ret - 1 then
                            timer_cnt <= 0;
                            state     <= S10_OPENING_ORIGIN;
                        else
                            travel_cnt <= travel_cnt + 1;
                        end if;

                    when S9_PAUSE_RET =>
                        -- Hold travel_cnt while paused
                        if rear_obs = '0' then
                            state <= S8_MOVING_RET;
                        end if;

                    when S10_OPENING_ORIGIN =>
                        if timer_cnt >= T_1S_CYCLES - 1 then
                            timer_cnt  <= 0;
                            travel_cnt <= 0;
                            state      <= S0_IDLE;
                        else
                            timer_cnt <= timer_cnt + 1;
                        end if;
                end case;
            end if;
        end if;
    end process;

    -- Pure Moore output decoding (strictly function of present state)
    process(state)
    begin
        -- Safe defaults
        motor_en      <= '0';
        motor_dir     <= '1';
        servo_open    <= '0';
        st_moving_fwd <= '0';
        st_pause_fwd  <= '0';
        st_moving_ret <= '0';
        st_pause_ret  <= '0';
        st_wait_hand  <= '0';
        st_alarm_3s   <= '0';
        state_code    <= "0000";

        case state is
            when S0_IDLE =>
                servo_open    <= '1';
                state_code    <= "0000";

            when S1_CLOSING_START =>
                state_code    <= "0001";

            when S2_MOVING_FWD =>
                motor_en      <= '1';
                st_moving_fwd <= '1';
                state_code    <= "0010";

            when S3_PAUSE_FWD =>
                st_pause_fwd  <= '1';
                state_code    <= "0011";

            when S4_ALARM_3S =>
                st_alarm_3s   <= '1';
                state_code    <= "0100";

            when S5_WAIT_HAND =>
                st_wait_hand  <= '1';
                state_code    <= "0101";

            when S6_OPENING_DEST =>
                servo_open    <= '1';
                state_code    <= "0110";

            when S7_CLOSING_RET =>
                motor_dir     <= '0';
                state_code    <= "0111";

            when S8_MOVING_RET =>
                motor_en      <= '1';
                motor_dir     <= '0';
                st_moving_ret <= '1';
                state_code    <= "1000";

            when S9_PAUSE_RET =>
                motor_dir     <= '0';
                st_pause_ret  <= '1';
                state_code    <= "1001";

            when S10_OPENING_ORIGIN =>
                servo_open    <= '1';
                state_code    <= "1010";
        end case;
    end process;
end architecture behavioral;