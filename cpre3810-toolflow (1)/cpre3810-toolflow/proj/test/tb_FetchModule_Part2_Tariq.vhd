library IEEE;
use IEEE.std_logic_1164.all;
use IEEE.numeric_std.all;

entity tb_FetchModule_Part2 is
end tb_FetchModule_Part2;

architecture behavior of tb_FetchModule_Part2 is

    component FetchModule is
        generic(N : integer := 32);
        port(
            i_rs1_data, i_rs2_data : in std_logic_vector(31 downto 0);
            i_instruction : in std_logic_vector(31 downto 0);
            pc_addr_imm : in std_logic_vector(31 downto 0);
            i_instruction_pc : in std_logic_vector(31 downto 0);
            CLK, reset : in std_logic;
            i_stall : in std_logic;
            o_pc : out std_logic_vector(31 downto 0);
            o_pc_plus4 : out std_logic_vector(31 downto 0);
            o_pc_plus_imm : out std_logic_vector(31 downto 0);
            o_redirect : out std_logic
        );
    end component;

    signal CLK : std_logic := '0';
    signal reset : std_logic := '0';
    signal i_stall : std_logic := '0';

    signal i_rs1_data : std_logic_vector(31 downto 0) := (others => '0');
    signal i_rs2_data : std_logic_vector(31 downto 0) := (others => '0');
    signal i_instruction : std_logic_vector(31 downto 0) := x"00000013";
    signal pc_addr_imm : std_logic_vector(31 downto 0) := (others => '0');
    signal i_instruction_pc : std_logic_vector(31 downto 0) := x"00400000";

    signal o_pc : std_logic_vector(31 downto 0);
    signal o_pc_plus4 : std_logic_vector(31 downto 0);
    signal o_pc_plus_imm : std_logic_vector(31 downto 0);
    signal o_redirect : std_logic;

    signal finished : boolean := false;

    constant CLK_PERIOD : time := 10 ns;

begin

    DUT : FetchModule
        generic map(N => 32)
        port map(
            i_rs1_data => i_rs1_data,
            i_rs2_data => i_rs2_data,
            i_instruction => i_instruction,
            pc_addr_imm => pc_addr_imm,
            i_instruction_pc => i_instruction_pc,
            CLK => CLK,
            reset => reset,
            i_stall => i_stall,
            o_pc => o_pc,
            o_pc_plus4 => o_pc_plus4,
            o_pc_plus_imm => o_pc_plus_imm,
            o_redirect => o_redirect
        );

    -- Generate the clock
    clock_process : process
    begin
        while not finished loop
            CLK <= '0';
            wait for CLK_PERIOD / 2;
            CLK <= '1';
            wait for CLK_PERIOD / 2;
        end loop;
        wait;
    end process;

    test_process : process

        variable saved_pc : std_logic_vector(31 downto 0);

        --  Wait for the PC register to update
        procedure next_cycle is
        begin
            wait until rising_edge(CLK);
            wait for 1 ns;
        end procedure;

        -- Check the branch decision and next PC
        procedure test_branch(
            instruction : std_logic_vector(31 downto 0);
            rs1 : std_logic_vector(31 downto 0);
            rs2 : std_logic_vector(31 downto 0);
            expected_redirect : std_logic;
            test_name : string
        ) is
            variable expected_pc : std_logic_vector(31 downto 0);
        begin
            i_instruction <= instruction;
            i_rs1_data <= rs1;
            i_rs2_data <= rs2;
            i_instruction_pc <= x"00400100";
            pc_addr_imm <= x"00000010";
            i_stall <= '0';

            if expected_redirect = '1' then
                expected_pc := x"00400110";
            else
                expected_pc := std_logic_vector(unsigned(o_pc) + 4);
            end if;

            wait for 1 ns;

            assert o_redirect = expected_redirect
                report test_name & " redirect FAILED"
                severity failure;

            next_cycle;

            assert o_pc = expected_pc
                report test_name & " PC FAILED"
                severity failure;

            report test_name & " PASSED";
        end procedure;

    begin

        -- Test 1 - Reset
        reset <= '1';
        next_cycle;

        assert o_pc = x"00400000"
            report "Reset FAILED"
            severity failure;

        reset <= '0';

        report "Reset PASSED";


        -- Test 2 - Normal PC increment
        i_instruction <= x"00000013";
        i_stall <= '0';

        next_cycle;

        assert o_pc = x"00400004"
            report "PC increment FAILED"
            severity failure;

        assert o_pc_plus4 = x"00400008"
            report "PC plus 4 FAILED"
            severity failure;

        report "PC increment PASSED";


        -- Test 3 - BEQ taken and not taken
        test_branch(
            x"00000063",
            x"00000005",
            x"00000005",
            '1',
            "BEQ taken"
        );

        test_branch(
            x"00000063",
            x"00000005",
            x"00000006",
            '0',
            "BEQ not taken"
        );


        --  Test 4 - BNE taken and not taken
        test_branch(
            x"00001063",
            x"00000005",
            x"00000006",
            '1',
            "BNE taken"
        );

        test_branch(
            x"00001063",
            x"00000005",
            x"00000005",
            '0',
            "BNE not taken"
        );


        -- Test 5 - BLT signed comparison
        test_branch(
            x"00004063",
            x"FFFFFFFF",
            x"00000001",
            '1',
            "BLT taken"
        );

        test_branch(
            x"00004063",
            x"00000001",
            x"FFFFFFFF",
            '0',
            "BLT not taken"
        );


        -- Test 6 - BGE signed comparison
        test_branch(
            x"00005063",
            x"00000001",
            x"FFFFFFFF",
            '1',
            "BGE taken"
        );

        test_branch(
            x"00005063",
            x"FFFFFFFF",
            x"00000001",
            '0',
            "BGE not taken"
        );


        -- Test 7 - BLTU unsigned comparison
        test_branch(
            x"00006063",
            x"00000001",
            x"FFFFFFFF",
            '1',
            "BLTU taken"
        );

        test_branch(
            x"00006063",
            x"FFFFFFFF",
            x"00000001",
            '0',
            "BLTU not taken"
        );


        -- Test 8 - BGEU unsigned comparison
        test_branch(
            x"00007063",
            x"FFFFFFFF",
            x"00000001",
            '1',
            "BGEU taken"
        );

        test_branch(
            x"00007063",
            x"00000001",
            x"FFFFFFFF",
            '0',
            "BGEU not taken"
        );


        -- Test 9 - JAL
        i_instruction <= x"0000006F";
        i_instruction_pc <= x"00400200";
        pc_addr_imm <= x"00000020";

        wait for 1 ns;

        assert o_redirect = '1'
            report "JAL redirect FAILED"
            severity failure;

        next_cycle;

        assert o_pc = x"00400220"
            report "JAL target FAILED"
            severity failure;

        report "JAL PASSED";


        -- Test 10 - JALR and clearing bit zero
        i_instruction <= x"00000067";
        i_rs1_data <= x"00400300";
        pc_addr_imm <= x"00000005";

        wait for 1 ns;

        assert o_redirect = '1'
            report "JALR redirect FAILED"
            severity failure;

        next_cycle;

        assert o_pc = x"00400304"
            report "JALR target FAILED"
            severity failure;

        report "JALR PASSED";


        -- test 11 - Stall a normal instruction
        i_instruction <= x"00000013";
        i_stall <= '1';
        saved_pc := o_pc;

        next_cycle;

        assert o_pc = saved_pc
            report "Normal instruction stall FAILED"
            severity failure;

        assert o_redirect = '0'
            report "Normal stall redirect FAILED"
            severity failure;

        report "Normal instruction stall PASSED";


        -- Test 12 - Stall a taken branch
        i_instruction <= x"00000063";
        i_rs1_data <= x"00000005";
        i_rs2_data <= x"00000005";
        i_instruction_pc <= x"00400400";
        pc_addr_imm <= x"00000010";

        wait for 1 ns;

        assert o_redirect = '0'
            report "Stalled branch redirect FAILED"
            severity failure;

        next_cycle;

        assert o_pc = saved_pc
            report "Stalled branch PC FAILED"
            severity failure;

        next_cycle;

        assert o_pc = saved_pc
            report "Multiple cycle stall FAILED"
            severity failure;

        report "Taken branch stall PASSED";


        -- Test 13 - Release the branch stall
        i_stall <= '0';

        wait for 1 ns;

        assert o_redirect = '1'
            report "Branch stall release redirect FAILED"
            severity failure;

        next_cycle;

        assert o_pc = x"00400410"
            report "Branch stall release PC FAILED"
            severity failure;

        report "Branch stall release PASSED";


        -- Test 14 - Stall JAL
        i_instruction <= x"0000006F";
        i_instruction_pc <= x"00400500";
        pc_addr_imm <= x"00000020";
        i_stall <= '1';
        saved_pc := o_pc;

        wait for 1 ns;

        assert o_redirect = '0'
            report "Stalled JAL redirect FAILED"
            severity failure;

        next_cycle;

        assert o_pc = saved_pc
            report "Stalled JAL PC FAILED"
            severity failure;

        report "JAL stall PASSED";


        -- Test 15 - Release JAL stall
        i_stall <= '0';

        next_cycle;

        assert o_pc = x"00400520"
            report "JAL stall release FAILED"
            severity failure;

        report "JAL stall release PASSED";


        -- Test 16 - Stall JALR
        i_instruction <= x"00000067";
        i_rs1_data <= x"00400600";
        pc_addr_imm <= x"00000005";
        i_stall <= '1';
        saved_pc := o_pc;

        wait for 1 ns;

        assert o_redirect = '0'
            report "Stalled JALR redirect FAILED"
            severity failure;

        next_cycle;

        assert o_pc = saved_pc
            report "Stalled JALR PC FAILED"
            severity failure;

        report "JALR stall PASSED";


        -- Test 17 - Release JALR stall
        i_stall <= '0';

        next_cycle;

        assert o_pc = x"00400604"
            report "JALR stall release FAILED"
            severity failure;

        report "JALR stall release PASSED";


        -- Test 18 - Resume normal operation
        i_instruction <= x"00000013";
        i_stall <= '0';

        next_cycle;

        assert o_pc = x"00400608"
            report "Normal operation after stall FAILED"
            severity failure;

        assert o_redirect = '0'
            report "Final redirect FAILED"
            severity failure;

        report "Normal operation after stall PASSED";


        -- End the simulation
        report "ALL FETCH MODULE TESTS PASSED"
            severity note;

        finished <= true;

        wait;

    end process;

end behavior;
