library work;
use work.keccak_globals.all;
use work.sha3_globals.all;

library ieee;
use ieee.std_logic_1164.all;
use ieee.std_logic_arith.all;

entity control_unit is
    port(
        clk: in std_logic;
        rst_n: in std_logic;
        clock_en: in std_logic;

        -- inputs from wrapper/datapath
        clear: in std_logic;
        din_valid: in std_logic;
        last_block: in std_logic;
        keccak_input_valid: in std_logic;
        keccak_stage_busy: in std_logic;
        absorb_stage_over: in std_logic;
        done_counter: in std_logic;
        done_output_buffer: in std_logic;

        total_in_decoupling_buffer: in integer;
        total_in_keccak_stage: in integer;
        total_out_keccak_stage: in integer;

        -- debugging output for state
        control_unit_state: out std_logic_vector(2 downto 0);

        -- outputs to datapath
        init_keccak_state: out std_logic;
        keccak_stage_wants_data: out std_logic;
        absorb_or_squeeze: out std_logic;
        trigger_permutation: out std_logic;
        trigger_flush: out std_logic;

        -- outputs to wrapper
        ready_to_receive_data: out std_logic;
        state_done: out std_logic
    );
end entity;

architecture rtl of control_unit is

    type state_type is (
        IDLE,
        ABSORBING_WAIT_FOR_MESSAGE_BLOCK,
        ABSORBING_PROCESSING_MESSAGE_BLOCK,
        SQUEEZING_SEND_STATE_TO_PERMUTE_TO_OUTPUT,
        SQUEEZING_PERMUTE_STATE,
        DONE
    );
    signal state, next_state : state_type;

begin

with state select control_unit_state <=
    "000" when IDLE,
    "001" when ABSORBING_WAIT_FOR_MESSAGE_BLOCK,
    "011" when ABSORBING_PROCESSING_MESSAGE_BLOCK,
    "010" when SQUEEZING_SEND_STATE_TO_PERMUTE_TO_OUTPUT,
    "110" when SQUEEZING_PERMUTE_STATE,
    "111" when others; --DONE

update_state: process(clk, rst_n)
begin
    if rst_n = '0' then
        state <= IDLE;
    elsif rising_edge(clk) then
        if clock_en = '1' then
            if clear = '1' then
                state <= IDLE;
            else
                state <= next_state;
            end if;
        end if;
    end if;
end process;

update_signals: process(state, clear, din_valid, keccak_input_valid, absorb_stage_over,
                done_counter, done_output_buffer, total_in_decoupling_buffer,
                total_in_keccak_stage, total_out_keccak_stage)
begin
    -- default_assignments to prevent latches
    next_state              <= state;
    init_keccak_state       <= '0';
    keccak_stage_wants_data <= '0';
    absorb_or_squeeze       <= '0';
    trigger_permutation     <= '0';
    trigger_flush           <= '0';
    ready_to_receive_data   <= '0';
    state_done              <= '0';

    case state is
        when IDLE =>
            init_keccak_state <= '1';
            ready_to_receive_data <= '1';
            if din_valid = '1' then
                next_state <= ABSORBING_WAIT_FOR_MESSAGE_BLOCK;
            else
                next_state <= IDLE;
            end if;

        when ABSORBING_WAIT_FOR_MESSAGE_BLOCK =>
            if (total_in_decoupling_buffer > total_in_keccak_stage) and
               (total_in_keccak_stage = total_out_keccak_stage) and
               (keccak_input_valid = '0') then
                keccak_stage_wants_data <= '1';
            end if;
            ready_to_receive_data <= '1';

            if absorb_stage_over = '1' then
                next_state <= SQUEEZING_SEND_STATE_TO_PERMUTE_TO_OUTPUT;
            elsif keccak_input_valid = '1' then
                next_state <= ABSORBING_PROCESSING_MESSAGE_BLOCK;
            else
                next_state <= ABSORBING_WAIT_FOR_MESSAGE_BLOCK;
            end if;

        when ABSORBING_PROCESSING_MESSAGE_BLOCK =>
            keccak_stage_wants_data <= done_counter;
            trigger_permutation     <= '1';
            ready_to_receive_data <= '1';

            if absorb_stage_over = '1' and done_counter = '1' then
                next_state <= SQUEEZING_SEND_STATE_TO_PERMUTE_TO_OUTPUT;
            elsif absorb_stage_over = '0' and done_counter = '1' then
                next_state <= ABSORBING_WAIT_FOR_MESSAGE_BLOCK;
            else
                next_state <= ABSORBING_PROCESSING_MESSAGE_BLOCK;
            end if;

        when SQUEEZING_SEND_STATE_TO_PERMUTE_TO_OUTPUT =>
            absorb_or_squeeze <= '1';
            trigger_flush     <= '1';
            ready_to_receive_data <= '0';

            if done_output_buffer = '1' then
                next_state <= DONE;
            else
                next_state <= SQUEEZING_PERMUTE_STATE;
            end if;

        when SQUEEZING_PERMUTE_STATE =>
            absorb_or_squeeze   <= '1';
            trigger_permutation <= '1';
            ready_to_receive_data <= '0';

            if done_output_buffer = '1' then
                next_state <= DONE;
            elsif done_counter = '1' then
                next_state <= SQUEEZING_SEND_STATE_TO_PERMUTE_TO_OUTPUT;
            else
                next_state <= SQUEEZING_PERMUTE_STATE;
            end if;

        when DONE =>
            state_done        <= '1';
            absorb_or_squeeze <= '1';
            ready_to_receive_data <= '0';

            if clear = '1' then -- rst_n='0' or clear='1' will take FSM back to IDLE for new run
                next_state <= IDLE;
            else
                next_state <= DONE;
            end if;

        when others =>
            next_state <= IDLE;
    end case;
end process;

end rtl;