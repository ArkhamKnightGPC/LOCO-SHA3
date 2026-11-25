library work;
use work.keccak_globals.all;
use work.sha3_globals.all;

library ieee;
use ieee.std_logic_1164.all;
use ieee.std_logic_arith.all;

entity decoupling_buffer_output is
    generic(
        data_width: natural := 32;
        num_waiting_FFs: natural := 2 -- chain of FFs where stage to the left of the decoupling buffer can queue data
        -- stage to the right of the decoupling buffer has a single FF with data being consumed!
    );
    port(
        clk: in std_logic;
        rst_n: in std_logic;
        clock_en: in std_logic;
        clear: in std_logic;
        sha3_mode: in std_logic_vector(2 downto 0);
        output_length: in integer;
        din_valid: in std_logic;
        left_stage_wants_to_load: in std_logic; -- stage to the left of the decoupling buffer signals it has new data element ready
        left_stage_new_data: in std_logic_vector(data_width-1 downto 0);
        right_stage_wants_new_data: in std_logic; -- stage to the right of the decoupling buffer signals it wants to consume a data element
        --total_in_decoupling_buffer: out integer;
        tx_ready: out std_logic;
        all_data_consumed: out std_logic;
        right_stage_data_valid: out std_logic;
        right_stage_data: out std_logic_vector(data_width-1 downto 0)
    );
end entity decoupling_buffer_output;

architecture rtl of decoupling_buffer_output is

constant num_FFs: natural := num_waiting_FFs + 1;
constant zero_data: std_logic_vector(data_width-1 downto 0) := (others=>'0');

type FF_data_signals is array(num_FFs-1 downto 0) of std_logic_vector(data_width-1 downto 0);
signal FF_d, FF_q: FF_data_signals;

signal FF_en, should_be_shifted: std_logic_vector(num_FFs-1 downto 0);
signal valid_d, valid_q, valid_q_AND: std_logic_vector(num_FFs-1 downto 0);

signal total_in, total_out  : integer := 0;
signal left_stage_should_load, right_stage_data_valid_reg: std_logic;
signal left_stage_bits_counter: integer := 0;

signal tx_ready_internal: std_logic;

begin

--when Keccak permutation stage wants to load => check if it needs to AND if buffer can take it => if not, then stall Keccak permutatation stage!!
FF_d(0) <= left_stage_new_data;
valid_d(0) <= left_stage_wants_to_load and left_stage_should_load and tx_ready_internal;

valid_q_AND(0) <= valid_q(0);
tx_ready_internal <= not valid_q_AND(num_FFs-1); -- if all FFs have valid data => buffer must reject incoming writes!
tx_ready <= tx_ready_internal;

l0: for i in 0 to num_FFs-1 generate
    FF_i: entity work.decoupling_buffer_reg
        generic map(N => data_width)
        port map(
            clk => clk,
            rst_n => rst_n,
            clock_en => clock_en,
            clear => clear,
            en => FF_en(i),
            valid_d => valid_d(i),
            d => FF_d(i),
            valid_q => valid_q(i),
            q => FF_q(i)
        );
    chain_FFs: if i > 0 generate
        FF_d(i) <= FF_q(i-1);
        valid_d(i) <= valid_q(i-1);
        valid_q_AND(i) <= valid_q_AND(i-1) and valid_q(i);
    end generate;
end generate;

-- def(bubble) indices i_1 > i_2 > ... > i_{k-1} > i_k such that valid_d(i_1)=...valid_d(i_{k-1})='1' and valid_d(i_k)='0'
-- and valid_q(i_2)=...valid_d(i_k)='1' and valid_q(i_1)='0'
-- Idea: WE WANT TO SHIFT BUBBLES IN THE CHAIN TO REDUCE BLOCKS OF ZERO SITTING BETWEEN BLOCKS OF 1s IN valid_q
process(valid_d)
    -- because the bubble detection logic in valid_d/valid_q is recursive, we use a process variable to simplify the code!
    -- using a relatively small num_FFs parameter is important so the synthesized circuit does not blow up in size!
    variable is_in_bubble : std_logic;
begin
    -- BASE CASE: rightmost register is in a bubble <=> it is in the head of a bubble
    is_in_bubble := valid_d(num_FFs - 1) and not valid_q(num_FFs - 1);
    should_be_shifted(num_FFs -1) <= is_in_bubble;

    for i in num_FFs - 2 downto 0 loop
        -- flip flop i should be shifted <=> it's inside current bubble OR can start a new one
        should_be_shifted(i) <= is_in_bubble or (valid_d(i) and not valid_q(i));

        -- next element will necessarily extend current bubble if flip flop i extended previous bubble OR started a new one
        is_in_bubble := (valid_d(i) and is_in_bubble) or (valid_d(i) and not valid_q(i) and not is_in_bubble);
    end loop;
end process;

gen_ff_en: for i in 0 to num_FFs - 1 generate
    -- EXTREME CASE: when right stage requests data, we shift everyone!!
    -- otherwise, we shift only when a left stage load forces us to, and we follow the should_be_shifted recommendation
    FF_en(i) <= (left_stage_wants_to_load and should_be_shifted(i)) or right_stage_wants_new_data;
end generate gen_ff_en;

process(clk, rst_n)
begin
    if rst_n = '0' then
        total_in <= 0;
        total_out <= 0;
        right_stage_data_valid_reg <= '0';
        left_stage_bits_counter <= 0;
    elsif rising_edge(clk) then
        if clock_en = '1' then
            if clear = '1' then
                total_in <= 0;
                total_out <= 0;
                right_stage_data_valid_reg <= '0';
                left_stage_bits_counter <= 0;
            else
                if (right_stage_wants_new_data='1' and right_stage_data_valid_reg='0') then
                    right_stage_data_valid_reg <= FF_en(num_FFs-1) and valid_d(num_FFs-1);
                else
                    right_stage_data_valid_reg <= '0';
                end if;

                if left_stage_wants_to_load = '1' and left_stage_should_load = '1' then
                    total_in <= total_in + 1;
                    left_stage_bits_counter <=
                        left_stage_bits_counter + SHA3_224_bitrate when sha3_mode="000" else
                        left_stage_bits_counter + SHA3_256_bitrate when sha3_mode="001" else
                        left_stage_bits_counter + SHA3_384_bitrate when sha3_mode="010" else
                        left_stage_bits_counter + SHA3_512_bitrate when sha3_mode="011" else
                        left_stage_bits_counter + SHAKE128_bitrate when sha3_mode="100" else
                        left_stage_bits_counter + SHAKE256_bitrate; -- when sha3_mode="101"
                end if;

                if right_stage_wants_new_data = '1' and valid_d(num_FFs-1) = '1' and FF_en(num_FFs-1)='1' then
                    total_out <= total_out + 1;
                end if;
            end if;
        end if;
    end if;
end process;

right_stage_data <= FF_q(num_FFs-1);
right_stage_data_valid <= right_stage_data_valid_reg;
left_stage_should_load <= '1' when left_stage_bits_counter < output_length else '0';

all_data_consumed <= '1' when (din_valid = '0' and left_stage_wants_to_load = '0' and total_in = total_out) else '0';
total_in_decoupling_buffer <= total_in;

end architecture rtl;