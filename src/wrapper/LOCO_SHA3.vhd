library work;
use work.keccak_globals.all;
use work.sha3_globals.all;

library ieee;
use ieee.std_logic_1164.all;
use ieee.std_logic_arith.all;

entity LOCO_SHA3 is
    port(
        clk: in  std_logic;
        rst_n: in  std_logic;
        clock_en: in std_logic; -- allow receiver of output stream to freeze LOCO-SHA3 register to prevent dropping output blocks
        clear: in std_logic;
        sha3_mode: in std_logic_vector(2 downto 0); -- 000 SHA3-224, 001 SHA3-256, 010 SHA3-384, 011 SHA3-512, 100 SHAKE128, 101 SHAKE256
        output_length: in integer;
        din: in std_logic_vector(7 downto 0);
        din_valid: in std_logic;
        last_block: in std_logic;
        ready_to_receive_data: out std_logic; -- signal transmitter of input stream that LOCO-SHAKE is ready to receive
        serial_out: out std_logic_vector(7 downto 0);
        serial_out_valid: out std_logic;
        done: out std_logic
    );
end entity LOCO_SHA3;

architecture rtl of LOCO_SHA3 is

signal keccak_stage_wants_data, absorb_or_squeeze, init_keccak_state,
    keccak_input_valid, keccak_stage_busy, trigger_flush,
    done_output_buffer, trigger_permutation, done_counter,
    all_data_consumed, absorb_stage_over, stall_control_unit_n, control_unit_clock_en: std_logic;

signal total_in_decoupling_buffer, total_in_keccak_stage, total_out_keccak_stage: integer;

begin

g0: entity work.datapath
    port map(
        clk => clk,
        rst_n => rst_n,
        clock_en => clock_en,
        clear => clear,
        sha3_mode => sha3_mode,
        output_length => output_length,
        din => din,
        din_valid => din_valid,
        last_block => last_block,
        keccak_stage_wants_data => keccak_stage_wants_data,
        absorb_or_squeeze => absorb_or_squeeze,
        init_keccak_state => init_keccak_state,
        trigger_permutation => trigger_permutation,
        trigger_flush => trigger_flush,
        keccak_input_valid => keccak_input_valid,
        keccak_stage_busy => keccak_stage_busy,
        done_counter => done_counter,
        done_output_buffer => done_output_buffer,
        stall_control_unit_n => stall_control_unit_n,

        total_in_decoupling_buffer => total_in_decoupling_buffer,
        total_in_keccak_stage => total_in_keccak_stage,
        total_out_keccak_stage => total_out_keccak_stage,

        absorb_stage_over => absorb_stage_over,
        serial_out => serial_out,
        serial_out_valid => serial_out_valid
    );

control_unit_clock_en <= clock_en and stall_control_unit_n;
g1: entity work.control_unit
    port map(
        clk => clk,
        rst_n => rst_n,
        clock_en => control_unit_clock_en,
        clear => clear,
        din_valid => din_valid,
        last_block => last_block,
        keccak_input_valid => keccak_input_valid,
        keccak_stage_busy => keccak_stage_busy,
        absorb_stage_over => absorb_stage_over,
        done_counter => done_counter,
        done_output_buffer => done_output_buffer,

        total_in_decoupling_buffer => total_in_decoupling_buffer,
        total_in_keccak_stage => total_in_keccak_stage,
        total_out_keccak_stage => total_out_keccak_stage,

        init_keccak_state => init_keccak_state,
        keccak_stage_wants_data => keccak_stage_wants_data,
        absorb_or_squeeze => absorb_or_squeeze,
        trigger_permutation => trigger_permutation,
        trigger_flush => trigger_flush,

        ready_to_receive_data => ready_to_receive_data,
        state_done => done
    );

end architecture rtl;

