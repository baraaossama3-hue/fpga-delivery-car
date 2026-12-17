library IEEE;
use IEEE.STD_LOGIC_1164.ALL;

entity sensor_buzzer_top is
    port (
        clk           : in  std_logic;   -- W5, 100 MHz
        btnC          : in  std_logic;   -- U18, global reset
        -- from main FSM (state flags)
        st_moving_fwd : in  std_logic;
	st_pause_fwd  : in  std_logic;   -- ADD THIS
        st_moving_ret : in  std_logic;
	st_pause_ret  : in  std_logic;   -- ADD THIS
        st_wait_hand  : in  std_logic;
        st_alarm_3s   : in  std_logic;
        alarm_done    : out std_logic;
        -- to main FSM
        front_obs     : out std_logic;
        rear_obs      : out std_logic;
        hand_det      : out std_logic;
        -- pins
        trig_front    : out std_logic;
        echo_front    : in  std_logic;
        trig_rear     : out std_logic;
        echo_rear     : in  std_logic;
        trig_box      : out std_logic;
        echo_box      : in  std_logic;
        buzzer        : out std_logic
    );
end sensor_buzzer_top;

architecture structural of sensor_buzzer_top is
    signal front_obs_i, rear_obs_i,en_front, en_rear : std_logic;--edited enfront and enrear
begin
	en_front <= st_moving_fwd or st_pause_fwd;
	en_rear  <= st_moving_ret or st_pause_ret;
    front_obs <= front_obs_i;
    rear_obs  <= rear_obs_i;

    u_sched : entity work.trig_scheduler
        port map (clk => clk, rst => btnC,
                  trig_f => trig_front, trig_r => trig_rear, trig_b => trig_box);

    u_front : entity work.echo_meter
        port map (clk => clk, rst => btnC, enable => en_front,
                  echo_in => echo_front, detect => front_obs_i);

    u_rear : entity work.echo_meter
        port map (clk => clk, rst => btnC, enable => en_rear,
                  echo_in => echo_rear, detect => rear_obs_i);

    u_box : entity work.echo_meter
        port map (clk => clk, rst => btnC, enable => st_wait_hand,
                  echo_in => echo_box, detect => hand_det);

    u_buzz : entity work.buzzer_ctrl
        port map (clk => clk, rst => btnC,
                  alarm_state => st_alarm_3s,
                  moving_fwd  => st_moving_fwd,
                  moving_ret  => st_moving_ret,
                  front_obs   => front_obs_i,
                  rear_obs    => rear_obs_i,
                  alarm_done  => alarm_done,
                  buzzer      => buzzer);
end structural;