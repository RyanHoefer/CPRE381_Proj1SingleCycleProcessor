library IEEE;
use IEEE.std_logic_1164.all;

entity tb_pipelineRegisters is
  generic (gCLK_HPER : time := 50 ns);
end entity tb_pipelineRegisters;

architecture behavior of tb_pipelineRegisters is
  constant cCLK_PER : time := gCLK_HPER * 2;

  subtype t_word is std_logic_vector(31 downto 0);
  constant cNOP  : t_word := x"00000013";
  constant cZERO : t_word := (others => '0');

  signal s_CLK  : std_logic;
  signal s_RST  : std_logic;
  signal s_done : boolean := false;

  -- Independent controls for each pipeline register.
  signal s_if_id_stall,  s_if_id_flush  : std_logic := '0';
  signal s_id_ex_stall,  s_id_ex_flush  : std_logic := '0';
  signal s_ex_mem_stall, s_ex_mem_flush : std_logic := '0';
  signal s_mem_wb_stall, s_mem_wb_flush : std_logic := '0';

  -- PC+4 carries a distinct test value through all four registers.
  signal s_if_instruction : t_word := cNOP;
  signal s_if_pc, s_if_pc_plus4 : t_word := cZERO;
  signal s_id_instruction, s_id_pc, s_id_pc_plus4 : t_word;
  signal s_ex_pc_plus4, s_mem_pc_plus4, s_wb_pc_plus4 : t_word;

  signal s_id_active, s_ex_mem_write, s_mem_mem_write : std_logic;
  signal s_ex_reg_write, s_mem_reg_write, s_wb_reg_write : std_logic;
  signal s_ex_halt, s_mem_halt, s_wb_halt : std_logic;

begin
  -- Drive synthetic write and halt controls for each non-bubble payload.
  s_id_active <= '0' when s_id_instruction = cNOP else '1';

  IF_ID_DUT : entity work.IF_ID
    port map (
      i_clk         => s_CLK,
      i_rst         => s_RST,
      i_stall       => s_if_id_stall,
      i_flush       => s_if_id_flush,
      i_instruction => s_if_instruction,
      i_pc          => s_if_pc,
      i_pc_plus4    => s_if_pc_plus4,
      o_instruction => s_id_instruction,
      o_pc          => s_id_pc,
      o_pc_plus4    => s_id_pc_plus4
    );

  ID_EX_DUT : entity work.ID_EX
    port map (
      i_clk              => s_CLK,
      i_rst              => s_RST,
      i_stall            => s_id_ex_stall,
      i_flush            => s_id_ex_flush,
      i_read_data1       => cZERO,
      i_read_data2       => cZERO,
      i_immediate        => cZERO,
      i_pc_plus4         => s_id_pc_plus4,
      i_pc_plus_imm      => cZERO,
      i_rd               => (others => '0'),
      i_alu_src          => '0',
      i_alu_control      => '0',
      i_select_alu_out   => (others => '0'),
      i_sign             => '0',
      i_dir              => '0',
      i_arith            => '0',
      i_mem_write        => s_id_active,
      i_select_data_size => (others => '0'),
      i_reg_write        => s_id_active,
      i_result_src       => (others => '0'),
      i_halt             => s_id_active,
      i_rs1              => (others => '0'),
      i_rs2              => (others => '0'),
      i_uses_rs1         => '0',
      i_uses_rs2         => '0',
      o_rs1              => open,
      o_rs2              => open,
      o_uses_rs1         => open,
      o_uses_rs2         => open,
      o_read_data1       => open,
      o_read_data2       => open,
      o_immediate        => open,
      o_pc_plus4         => s_ex_pc_plus4,
      o_pc_plus_imm      => open,
      o_rd               => open,
      o_alu_src          => open,
      o_alu_control      => open,
      o_select_alu_out   => open,
      o_sign             => open,
      o_dir              => open,
      o_arith            => open,
      o_mem_write        => s_ex_mem_write,
      o_select_data_size => open,
      o_reg_write        => s_ex_reg_write,
      o_result_src       => open,
      o_halt             => s_ex_halt
    );

  EX_MEM_DUT : entity work.EX_MEM
    port map (
      i_clk              => s_CLK,
      i_rst              => s_RST,
      i_stall            => s_ex_mem_stall,
      i_flush            => s_ex_mem_flush,
      i_alu_result       => cZERO,
      i_store_data       => cZERO,
      i_immediate        => cZERO,
      i_pc_plus4         => s_ex_pc_plus4,
      i_pc_plus_imm      => cZERO,
      i_rd               => (others => '0'),
      i_mem_write        => s_ex_mem_write,
      i_select_data_size => (others => '0'),
      i_sign             => '0',
      i_reg_write        => s_ex_reg_write,
      i_result_src       => (others => '0'),
      i_halt             => s_ex_halt,
      o_alu_result       => open,
      o_store_data       => open,
      o_immediate        => open,
      o_pc_plus4         => s_mem_pc_plus4,
      o_pc_plus_imm      => open,
      o_rd               => open,
      o_mem_write        => s_mem_mem_write,
      o_select_data_size => open,
      o_sign             => open,
      o_reg_write        => s_mem_reg_write,
      o_result_src       => open,
      o_halt             => s_mem_halt
    );

  MEM_WB_DUT : entity work.MEM_WB
    port map (
      i_clk         => s_CLK,
      i_rst         => s_RST,
      i_stall       => s_mem_wb_stall,
      i_flush       => s_mem_wb_flush,
      i_alu_result  => cZERO,
      i_load_data   => cZERO,
      i_immediate   => cZERO,
      i_pc_plus4    => s_mem_pc_plus4,
      i_pc_plus_imm => cZERO,
      i_rd          => (others => '0'),
      i_reg_write   => s_mem_reg_write,
      i_result_src  => (others => '0'),
      i_halt        => s_mem_halt,
      o_alu_result  => open,
      o_load_data   => open,
      o_immediate   => open,
      o_pc_plus4    => s_wb_pc_plus4,
      o_pc_plus_imm => open,
      o_rd         => open,
      o_reg_write  => s_wb_reg_write,
      o_result_src => open,
      o_halt       => s_wb_halt
    );

  P_CLK : process
  begin
    while not s_done loop
      s_CLK <= '0';
      wait for gCLK_HPER;
      s_CLK <= '1';
      wait for gCLK_HPER;
    end loop;
    s_CLK <= '0';
    wait;
  end process P_CLK;

  P_TB : process
    constant cTEST_INSTRUCTION : t_word := x"00100093"; -- addi x1, x0, 1
    constant cTEST_PC          : t_word := x"00000020";
    constant cTEST_PC_PLUS4    : t_word := x"00000024";
    constant cTEST_PC_PLUS8    : t_word := x"00000028";
    constant cTEST_PC_PLUS12   : t_word := x"0000002C";
    constant cTEST_PC_PLUS16   : t_word := x"00000030";
  begin
    -- Reset the pipeline before applying test inputs.
    s_RST <= '1';
    wait for cCLK_PER;
    assert s_id_instruction = cNOP and s_id_pc = cZERO
      and s_id_pc_plus4 = cZERO and s_ex_pc_plus4 = cZERO
      and s_mem_pc_plus4 = cZERO and s_wb_pc_plus4 = cZERO
      report "Reset: expected a NOP in IF/ID and zero PC values"
      severity failure;
    s_RST <= '0';

    -- Drive inputs, wait for cCLK_PER, then assert the expected outputs.
    -------------------------------------------------------------------------------------------------------
    -- Test 1
    -- Single instruction: inject one instruction and check its PC+4 at each stage.
    -------------------------------------------------------------------------------------------------------

    s_if_instruction <= cTEST_INSTRUCTION;
    s_if_pc          <= cTEST_PC;
    s_if_pc_plus4    <= cTEST_PC_PLUS4;
    wait for cCLK_PER;
    assert s_id_instruction = cTEST_INSTRUCTION and s_id_pc = cTEST_PC
      and s_id_pc_plus4 = cTEST_PC_PLUS4 and s_ex_pc_plus4 = cZERO
      and s_mem_pc_plus4 = cZERO and s_wb_pc_plus4 = cZERO
      report "Cycle 1: expected the test instruction in IF/ID"
      severity failure;

    -- Feed a bubble so the test value enters the pipeline only once.
    s_if_instruction <= cNOP;
    s_if_pc          <= cZERO;
    s_if_pc_plus4    <= cZERO;
    wait for cCLK_PER;
    assert s_id_pc_plus4 = cZERO and s_ex_pc_plus4 = cTEST_PC_PLUS4
      and s_mem_pc_plus4 = cZERO and s_wb_pc_plus4 = cZERO
      report "Cycle 2: expected the test PC+4 in ID/EX"
      severity failure;

    wait for cCLK_PER;
    assert s_ex_pc_plus4 = cZERO and s_mem_pc_plus4 = cTEST_PC_PLUS4
      and s_wb_pc_plus4 = cZERO
      report "Cycle 3: expected the test PC+4 in EX/MEM"
      severity failure;

    wait for cCLK_PER;
    assert s_mem_pc_plus4 = cZERO and s_wb_pc_plus4 = cTEST_PC_PLUS4
      report "Cycle 4: expected the test PC+4 in MEM/WB"
      severity failure;
    report "Pipeline latency test passed" severity note;
    -------------------------------------------------------------------------------------------------------
    -- Test 2
    -- Back-to-back inputs: feed a distinct PC+4 on each of four cycles.
    -------------------------------------------------------------------------------------------------------
    s_if_instruction <= cTEST_INSTRUCTION;
    s_if_pc          <= cTEST_PC;
    s_if_pc_plus4    <= cTEST_PC_PLUS4;
    wait for cCLK_PER;
    assert s_id_instruction = cTEST_INSTRUCTION and s_id_pc = cTEST_PC
      and s_id_pc_plus4 = cTEST_PC_PLUS4 and s_ex_pc_plus4 = cZERO
      and s_mem_pc_plus4 = cZERO and s_wb_pc_plus4 = cZERO
      report "Back-to-back cycle 1: expected the first value in IF/ID"
      severity failure;

    s_if_pc          <= cTEST_PC_PLUS4;
    s_if_pc_plus4    <= cTEST_PC_PLUS8;
    wait for cCLK_PER;
    assert s_id_pc_plus4 = cTEST_PC_PLUS8 and s_ex_pc_plus4 = cTEST_PC_PLUS4
      and s_mem_pc_plus4 = cZERO and s_wb_pc_plus4 = cZERO
      report "Back-to-back cycle 2: expected the second value in IF/ID and first in ID/EX"
      severity failure;

    s_if_pc          <= cTEST_PC_PLUS8;
    s_if_pc_plus4    <= cTEST_PC_PLUS12;
    wait for cCLK_PER;
    assert s_id_pc_plus4 = cTEST_PC_PLUS12 and s_ex_pc_plus4 = cTEST_PC_PLUS8
      and s_mem_pc_plus4 = cTEST_PC_PLUS4 and s_wb_pc_plus4 = cZERO
      report "Back-to-back cycle 3: expected the first value in EX/MEM"
      severity failure;

    s_if_pc          <= cTEST_PC_PLUS12;
    s_if_pc_plus4    <= cTEST_PC_PLUS16;
    wait for cCLK_PER;
    assert s_id_pc_plus4 = cTEST_PC_PLUS16 and s_ex_pc_plus4 = cTEST_PC_PLUS12
      and s_mem_pc_plus4 = cTEST_PC_PLUS8 and s_wb_pc_plus4 = cTEST_PC_PLUS4
      report "Back-to-back cycle 4: expected the first value in MEM/WB"
      severity failure;

    -- Feed bubbles and check the remaining values on consecutive cycles.
    s_if_instruction <= cNOP;
    s_if_pc          <= cZERO;
    s_if_pc_plus4    <= cZERO;
    wait for cCLK_PER;
    assert s_wb_pc_plus4 = cTEST_PC_PLUS8
      report "Back-to-back cycle 5: expected the second value in MEM/WB"
      severity failure;

    wait for cCLK_PER;
    assert s_wb_pc_plus4 = cTEST_PC_PLUS12
      report "Back-to-back cycle 6: expected the third value in MEM/WB"
      severity failure;

    wait for cCLK_PER;
    assert s_wb_pc_plus4 = cTEST_PC_PLUS16
      report "Back-to-back cycle 7: expected the fourth value in MEM/WB"
      severity failure;
    report "Back-to-back inputs test passed" severity note;
    -------------------------------------------------------------------------------------------------------
    -- Test 3
    -- Individual Stalls: Test individual stalls for each register.
    -------------------------------------------------------------------------------------------------------

    s_if_instruction <= cTEST_INSTRUCTION;
    s_if_id_stall    <= '1';
    s_if_pc          <= cTEST_PC;
    s_if_pc_plus4    <= cTEST_PC_PLUS4;
    wait for cCLK_PER;
    assert s_id_instruction = cNOP and s_id_pc = cZERO
      and s_id_pc_plus4 = cZERO
      report "Cycle 1: expected IF/ID to hold its bubble"
      severity failure;

    s_if_id_stall <= '0';
    s_id_ex_stall <= '1';
    wait for cCLK_PER;
    assert s_id_instruction = cTEST_INSTRUCTION and s_id_pc = cTEST_PC
      and s_id_pc_plus4 = cTEST_PC_PLUS4 and s_ex_pc_plus4 = cZERO
      report "Cycle 2: expected IF/ID to load and ID/EX to hold its bubble"
      severity failure;
    wait for cCLK_PER;

    assert s_id_pc_plus4 = cTEST_PC_PLUS4 and s_ex_pc_plus4 = cZERO
      report "ID/EX stall: expected ID/EX to hold its bubble"
      severity failure;

    s_id_ex_stall <= '0';
    wait for cCLK_PER;
    assert s_ex_pc_plus4 = cTEST_PC_PLUS4
      report "ID/EX stall released: expected ID/EX to load the test value"
      severity failure;

    s_ex_mem_stall <= '1';
    wait for cCLK_PER;
    assert s_ex_pc_plus4 = cTEST_PC_PLUS4 and s_mem_pc_plus4 = cZERO
      report "EX/MEM stall: expected EX/MEM to hold its bubble"
      severity failure;

    s_ex_mem_stall <= '0';
    wait for cCLK_PER;
    assert s_mem_pc_plus4 = cTEST_PC_PLUS4
      report "EX/MEM stall released: expected EX/MEM to load the test value"
      severity failure;

    s_mem_wb_stall <= '1';
    wait for cCLK_PER;
    assert s_mem_pc_plus4 = cTEST_PC_PLUS4 and s_wb_pc_plus4 = cZERO
      report "MEM/WB stall: expected MEM/WB to hold its bubble"
      severity failure;

    s_mem_wb_stall <= '0';
    wait for cCLK_PER;
    assert s_wb_pc_plus4 = cTEST_PC_PLUS4
      report "MEM/WB stall released: expected MEM/WB to load the test value"
      severity failure;

    report "Individual stall tests passed" severity note;

    -------------------------------------------------------------------------------------------------------
    -- Test 4
    -- Individual Flushes: Flush each register individually with live data in it.
    -------------------------------------------------------------------------------------------------------

    s_mem_wb_flush <= '1';
    wait for cCLK_PER;
    assert s_id_pc_plus4 = cTEST_PC_PLUS4 and s_ex_pc_plus4 = cTEST_PC_PLUS4
      and s_mem_pc_plus4 = cTEST_PC_PLUS4 and s_wb_pc_plus4 = cZERO
      and s_wb_reg_write = '0' and s_wb_halt = '0'
      report "MEM/WB flush: expected MEM/WB to clear"
      severity failure;

    s_mem_wb_flush <= '0';
    wait for cCLK_PER;
    assert s_wb_pc_plus4 = cTEST_PC_PLUS4
      report "MEM/WB flush released: expected MEM/WB to reload"
      severity failure;

    s_ex_mem_flush <= '1';
    wait for cCLK_PER;
    assert s_id_pc_plus4 = cTEST_PC_PLUS4 and s_ex_pc_plus4 = cTEST_PC_PLUS4
      and s_mem_pc_plus4 = cZERO and s_wb_pc_plus4 = cTEST_PC_PLUS4
      and s_mem_mem_write = '0' and s_mem_reg_write = '0' and s_mem_halt = '0'
      report "EX/MEM flush: expected EX/MEM to clear"
      severity failure;

    s_ex_mem_flush <= '0';
    wait for cCLK_PER;
    assert s_mem_pc_plus4 = cTEST_PC_PLUS4 and s_wb_pc_plus4 = cZERO
      report "EX/MEM flush released: expected the bubble to reach MEM/WB"
      severity failure;

    s_id_ex_flush <= '1';
    wait for cCLK_PER;
    assert s_id_pc_plus4 = cTEST_PC_PLUS4 and s_ex_pc_plus4 = cZERO
      and s_mem_pc_plus4 = cTEST_PC_PLUS4 and s_wb_pc_plus4 = cTEST_PC_PLUS4
      and s_ex_mem_write = '0' and s_ex_reg_write = '0' and s_ex_halt = '0'
      report "ID/EX flush: expected ID/EX to clear"
      severity failure;

    s_id_ex_flush <= '0';
    wait for cCLK_PER;
    assert s_ex_pc_plus4 = cTEST_PC_PLUS4 and s_mem_pc_plus4 = cZERO
      report "ID/EX flush released: expected the bubble to reach EX/MEM"
      severity failure;

    wait for cCLK_PER * 2;

    s_if_id_flush <= '1';
    wait for cCLK_PER;
    assert s_id_instruction = cNOP and s_id_pc = cZERO
      and s_id_pc_plus4 = cZERO and s_ex_pc_plus4 = cTEST_PC_PLUS4
      and s_mem_pc_plus4 = cTEST_PC_PLUS4 and s_wb_pc_plus4 = cTEST_PC_PLUS4
      report "IF/ID flush: expected IF/ID to output a NOP and zero PCs"
      severity failure;

    s_if_id_flush <= '0';
    wait for cCLK_PER;
    assert s_id_instruction = cTEST_INSTRUCTION and s_id_pc = cTEST_PC
      and s_id_pc_plus4 = cTEST_PC_PLUS4 and s_ex_pc_plus4 = cZERO
      report "IF/ID flush released: expected IF/ID to reload and ID/EX to get the bubble"
      severity failure;

    report "Individual flush tests passed" severity note;

    s_done <= true;
    wait;
  end process P_TB;
end architecture behavior;
