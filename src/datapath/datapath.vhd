library work;
use work.keccak_globals.all;
use work.sha3_globals.all;

library ieee;
use ieee.std_logic_1164.all;
use ieee.std_logic_arith.all;

entity datapath is
    port(
        clk: in std_logic;
        rst_n: in std_logic;
        clock_en: in std_logic;
        clear: in std_logic; -- clear input/output blocks for new SHA-3 computation
        sha3_mode: in std_logic_vector(2 downto 0); -- 000 SHA3-224, 001 SHA3-256, 010 SHA3-384, 011 SHA3-512, 100 SHAKE128, 101 SHAKE256
        output_length: in integer;

        -- inputs to input_processing_stage
        din: in std_logic_vector(7 downto 0);
        din_valid: in std_logic;
        last_block: in std_logic;

        -- from control_unit
        keccak_stage_wants_data: in std_logic;
        absorb_or_squeeze: in std_logic; -- 0 absorb, 1 squeeze
        init_keccak_state: in std_logic;
        trigger_permutation: in std_logic;
        trigger_flush: in std_logic;

        -- outputs to control_unit
        keccak_input_valid: out std_logic;
        keccak_stage_busy: out std_logic;
        done_counter: out std_logic;
        done_output_buffer: out std_logic;
        absorb_stage_over: out std_logic;
        stall_control_unit_n: out std_logic; --when output buffer is full, we need to stall the control_unit too!

        total_in_decoupling_buffer: out integer;
        total_in_keccak_stage: out integer;
        total_out_keccak_stage: out integer;

        -- outputs from output_buffer
        serial_out: out std_logic_vector(7 downto 0);
        serial_out_valid: out std_logic
    );
end entity datapath;

architecture rtl of datapath is

constant word_size: natural := 8;

signal last_block_flag, valid_message_block, all_data_consumed_internal: std_logic;
signal padded_message_block: std_logic_vector(SHAKE128_bitrate-1 downto 0);

signal buffer12_out_valid, buffer23_out_valid, buffer23_out_valid_edge, buffer23_right_stage_wants_new_data,
    flush_just_over, done_output_buffer_internal: std_logic;
signal buffer12_out, buffer23_out, last_used_parallel_in: std_logic_vector(SHAKE128_bitrate-1 downto 0);
signal permuted_state_valid, flush_in_progress, already_used_parallel_in: std_logic;
signal permuted_state : std_logic_vector(SHA3_state_width-1 downto 0);

signal total_out_keccak_stage_internal, total_in_decoupling_buffer12_internal,
    total_in_decoupling_buffer23_internal: integer := 0;

signal tx_ready_decoupling_buffer, clock_en_stall_keccak_stage: std_logic;

begin

stage1: entity work.input_processing_stage
    generic map(
        word_size => word_size
    )
    port map(
        clk => clk,
        rst_n => rst_n,
        clock_en => clock_en,
        clear => clear,
        sha3_mode => sha3_mode,
        din => din,
        din_valid => din_valid,
        last_block => last_block,
        last_block_flag => last_block_flag,
        valid_message_block => valid_message_block,
        padded_message_block => padded_message_block
    );

buffer12: entity work.decoupling_buffer_input
    generic map(
        data_width => SHAKE128_bitrate,
        num_waiting_FFs => 1
    )
    port map(
        clk => clk,
        rst_n => rst_n,
        clock_en => clock_en,
        clear => clear,
        din_valid => din_valid,
        left_stage_wants_to_load => valid_message_block,
        left_stage_new_data => padded_message_block,
        right_stage_wants_new_data => keccak_stage_wants_data,
        total_in_decoupling_buffer => total_in_decoupling_buffer12_internal,
        all_data_consumed => all_data_consumed_internal,
        right_stage_data_valid => buffer12_out_valid,
        right_stage_data => buffer12_out
    );
keccak_input_valid <= buffer12_out_valid;

clock_en_stall_keccak_stage <= clock_en and tx_ready_decoupling_buffer;
stall_control_unit_n <= tx_ready_decoupling_buffer;
stage2: entity work.keccak_permutation_stage
    port map(
        clk => clk,
        rst_n => rst_n,
        clock_en => clock_en_stall_keccak_stage,
        clear => clear,
        sha3_mode => sha3_mode,
        init_keccak_state => init_keccak_state,
        absorb_or_squeeze => absorb_or_squeeze,
        trigger_permutation => trigger_permutation,
        padded_message_block => buffer12_out,
        all_buffer_data_sent => all_data_consumed_internal,
        total_in_keccak_stage => total_in_keccak_stage,
        total_out_keccak_stage => total_out_keccak_stage_internal,
        busy => keccak_stage_busy,
        permuted_state_valid => permuted_state_valid,
        permuted_state => permuted_state
    );

done_counter <= permuted_state_valid;
done_output_buffer <= done_output_buffer_internal;

detect_flush_just_over: entity work.rising_edge_detector
port map(
    clk => clk,
    rst_n => rst_n,
    clock_en => clock_en,
    sig => not flush_in_progress,
    edge => flush_just_over
);

-- when does the output buffer need a new parallel_in ?
-- NECESSARY CONDITION: it has nothing to flush
-- NECESSARY CONDITION: rightmost register in decoupling_buffer cannot provide parallel_in or provides already used parallel_in
flush_trigger_gen: entity work.rising_edge_detector
    port map(
        clk => clk,
        rst_n => rst_n,
        clock_en => clock_en,
        sig => buffer23_out_valid,
        edge => buffer23_out_valid_edge
    );
p0: process(clk, rst_n)
begin
    if rst_n = '0' then
        last_used_parallel_in <= (others => '0');
    elsif rising_edge(clk) then
        if clock_en = '1' then
            if buffer23_out_valid_edge = '1' then
                last_used_parallel_in <= buffer23_out;
            end if;
        end if;
    end if;
end process;
already_used_parallel_in <= '1' when last_used_parallel_in = buffer23_out else '0';
buffer23_right_stage_wants_new_data <= (not flush_in_progress) and ( (not buffer23_out_valid) or already_used_parallel_in );

buffer23: entity work.decoupling_buffer_output
    generic map(
        data_width => SHAKE128_bitrate,
        num_waiting_FFs => 10
    )
    port map(
        clk => clk,
        rst_n => rst_n,
        clock_en => clock_en,
        clear => clear,
        sha3_mode => sha3_mode,
        output_length => output_length,
        din_valid => permuted_state_valid, -- IMPORTANT: we serialize state to output before permutation during SQUEEZE
        left_stage_wants_to_load => trigger_flush, -- so we trigger flush one cycle before triggering the new permutation
        left_stage_new_data => permuted_state(SHAKE128_bitrate-1 downto 0),
        right_stage_wants_new_data => buffer23_right_stage_wants_new_data,
        total_in_decoupling_buffer => total_in_decoupling_buffer23_internal,
        tx_ready => tx_ready_decoupling_buffer,
        all_data_consumed => open,
        right_stage_data_valid => buffer23_out_valid,
        right_stage_data => buffer23_out
    );


stage3: entity work.output_buffer
    generic map(
        word_size => word_size
    )
    port map(
        clk => clk,
        rst_n => rst_n,
        clock_en => clock_en,
        clear => clear,
        sha3_mode => sha3_mode,
        output_length => output_length,
        parallel_in => buffer23_out,
        parallel_in_valid => buffer23_out_valid,
        flush_in_progress => flush_in_progress,
        serial_out_valid => serial_out_valid,
        serial_out => serial_out,
        done => done_output_buffer_internal
    );

total_out_keccak_stage <= total_out_keccak_stage_internal;
total_in_decoupling_buffer <= total_in_decoupling_buffer12_internal;

absorb_stage_over <= '1' when -- detecting it for the first time <=> input stream over + popped from buffer + absorbed by keccak-f
    ((last_block_flag = '1' and all_data_consumed_internal = '1' and total_out_keccak_stage_internal = total_in_decoupling_buffer12_internal)
    or absorb_or_squeeze = '1') -- state machine is already in the squeeze states (detection happened some time ago)
    else '0';

end rtl;