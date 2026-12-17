library IEEE;
use IEEE.STD_LOGIC_1164.ALL;

entity buzzer_ctrl is
    generic (
        ALARM_CYCLES : natural := 300_000_000  -- 3.0 s @ 100 MHz
    );
    port (
        clk         : in  std_logic;
        rst         : in  std_logic;
        alarm_state : in  std_logic;  -- st_alarm_3s (S4)
        moving_fwd  : in  std_logic;  -- st_moving_fwd (S2)
        moving_ret  : in  std_logic;  -- st_moving_ret (S8)
        front_obs   : in  std_logic;  -- front_obs_i (stays '1' while paused)
        rear_obs    : in  std_logic;  -- rear_obs_i  (stays '1' while paused)
        alarm_done  : out std_logic;
        buzzer      : out std_logic
    );
end entity buzzer_ctrl;

architecture behavioral of buzzer_ctrl is
    signal dest_cnt   : natural range 0 to ALARM_CYCLES := 0;
    signal obs_cnt    : natural range 0 to ALARM_CYCLES := 0;
    signal dest_buzz  : std_logic := '0';
    signal obs_buzz   : std_logic := '0';
    signal obs_active : std_logic;
begin
    -- Front/rear sensors are only enabled during moving and pause states
    obs_active <= front_obs or rear_obs;
    buzzer     <= dest_buzz or obs_buzz;

    process(clk)
    begin
        if rising_edge(clk) then
            if rst = '1' then
                dest_cnt   <= 0;
                obs_cnt    <= 0;
                dest_buzz  <= '0';
                obs_buzz   <= '0';
                alarm_done <= '0';
            else
                -- 1. Final Destination 3-second alarm (S4: ALARM_3S)
                if alarm_state = '1' then
                    if dest_cnt < ALARM_CYCLES then
                        dest_cnt   <= dest_cnt + 1;
                        dest_buzz  <= '1';
                        alarm_done <= '0';
                    else
                        dest_buzz  <= '0';
                        alarm_done <= '1';
                    end if;
                else
                    dest_cnt   <= 0;
                    dest_buzz  <= '0';
                    alarm_done <= '0';
                end if;

                -- 2. Obstacle Pause 3-second alarm (S3: PAUSE_FWD / S9: PAUSE_RET)
                if obs_active = '1' then
                    if obs_cnt < ALARM_CYCLES then
                        obs_cnt  <= obs_cnt + 1;
                        obs_buzz <= '1';
                    else
                        obs_buzz <= '0';  -- Cap at 3.0 s even if obstacle stays
                    end if;
                else
                    obs_cnt  <= 0;
                    obs_buzz <= '0';
                end if;
            end if;
        end if;
    end process;
end architecture behavioral;
