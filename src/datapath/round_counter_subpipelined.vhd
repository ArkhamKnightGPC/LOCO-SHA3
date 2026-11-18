library ieee;
use ieee.std_logic_1164.all;
use ieee.std_logic_arith.all;
use ieee.std_logic_unsigned."+";
use ieee.std_logic_unsigned."<";

entity round_counter_subpipelined is
    port(
        clk: in std_logic;
        rst_n: in std_logic;
        clock_en: in std_logic;
        clear: in std_logic;
        sha3_mode: in std_logic_vector(2 downto 0); -- 000 SHA3-224, 001 SHA3-256, 010 SHA3-384, 011 SHA3-512, 100 SHAKE128, 101 SHAKE256
        en: in std_logic;
        round_number: out unsigned(4 downto 0); -- 24 rounds => count from 0 to 23
        done: out std_logic
    );
end entity round_counter_subpipelined;

architecture rtl of round_counter_subpipelined is
    constant count_limit: unsigned(4 downto 0) := "11000"; -- 24 = 16 + 8
    signal current_q, next_q: unsigned(4 downto 0);
    signal pipeline_stage_counter: unsigned(2 downto 0); -- 3 bits (count at most 5 pipeline stages)
begin
    -- EACH ROUND TAKES 5 CLOCK CYCLES FOR SHA3_MODE(1)=0 => ROUND_NUMBER INCREMENTS ONCE EVERY 5 CLOCK RISING EDGES!!
    -- EACH ROUND TAKES 3 CLOCK CYCLES FOR SHA3_MODE(1)=1 => ROUND_NUMBER INCREMENTS ONCE EVERY 3 CLOCK RISING EDGES!!
    update_q: process(clk, rst_n)
    begin
        if rst_n = '0' then
            current_q <= "00000";
        elsif rising_edge(clk) then
            if clock_en = '1' then
                if clear = '1' then
                    current_q <= "00000";
                    pipeline_stage_counter <= "000";
                elsif en = '1' then
                    -- unsigned type qualification is required by std_logic_arith
                    if pipeline_stage_counter = unsigned'("100") and sha3_mode(1)='0' then
                        current_q <= next_q;
                        pipeline_stage_counter <= unsigned'("000");
                    elsif pipeline_stage_counter = unsigned'("010") and sha3_mode(1)='1' then
                        current_q <= next_q;
                        pipeline_stage_counter <= unsigned'("000");
                    else
                        pipeline_stage_counter <= pipeline_stage_counter + 1;
                    end if;
                end if;
            end if;
        end if;
    end process;

    next_q <= current_q + 1 when current_q < 24 else count_limit;
    done <= '1' when current_q = count_limit else '0';
    round_number <= current_q;
end architecture;