library IEEE;
use IEEE.std_logic_1164.all;

entity tb_HazardAndForwarding is
  generic (gCLK_HPER : time := 50 ns);
end entity tb_HazardAndForwarding;

architecture behavior of tb_HazardAndForwarding is
  constant cCLK_PER : time := gCLK_HPER * 2;
  signal s_CLK      : std_logic;

  -- Hazard detection inputs and output
  signal h_id_rs1                  : std_logic_vector(4 downto 0) := (others => '0');
  signal h_id_rs2                  : std_logic_vector(4 downto 0) := (others => '0');
  signal h_id_uses_rs1             : std_logic := '0';
  signal h_id_uses_rs2             : std_logic := '0';
  signal h_id_needs_operands_in_id : std_logic := '0';
  signal h_ex_rd                   : std_logic_vector(4 downto 0) := (others => '0');
  signal h_ex_reg_write            : std_logic := '0';
  signal h_ex_result_src           : std_logic_vector(2 downto 0) := "000";
  signal h_mem_rd                  : std_logic_vector(4 downto 0) := (others => '0');
  signal h_mem_reg_write           : std_logic := '0';
  signal h_stall_id                : std_logic;

  -- Forwarding inputs and outputs
  signal f_ex_rs1         : std_logic_vector(4 downto 0) := (others => '0');
  signal f_ex_rs2         : std_logic_vector(4 downto 0) := (others => '0');
  signal f_ex_uses_rs1    : std_logic := '0';
  signal f_ex_uses_rs2    : std_logic := '0';
  signal f_mem_rd         : std_logic_vector(4 downto 0) := (others => '0');
  signal f_mem_reg_write  : std_logic := '0';
  signal f_mem_result_src : std_logic_vector(2 downto 0) := "000";
  signal f_wb_rd          : std_logic_vector(4 downto 0) := (others => '0');
  signal f_wb_reg_write   : std_logic := '0';
  signal f_forward_a      : std_logic_vector(1 downto 0);
  signal f_forward_b      : std_logic_vector(1 downto 0);

begin
  HAZARD_DUT : entity work.HazardDetectionUnit
    port map (
      i_id_rs1                  => h_id_rs1,
      i_id_rs2                  => h_id_rs2,
      i_id_uses_rs1             => h_id_uses_rs1,
      i_id_uses_rs2             => h_id_uses_rs2,
      i_id_needs_operands_in_id => h_id_needs_operands_in_id,
      i_ex_rd                   => h_ex_rd,
      i_ex_reg_write            => h_ex_reg_write,
      i_ex_result_src           => h_ex_result_src,
      i_mem_rd                  => h_mem_rd,
      i_mem_reg_write           => h_mem_reg_write,
      o_stall_id                => h_stall_id
    );

  FORWARDING_DUT : entity work.ForwardingUnit
    port map (
      i_ex_rs1         => f_ex_rs1,
      i_ex_rs2         => f_ex_rs2,
      i_ex_uses_rs1    => f_ex_uses_rs1,
      i_ex_uses_rs2    => f_ex_uses_rs2,
      i_mem_rd         => f_mem_rd,
      i_mem_reg_write  => f_mem_reg_write,
      i_mem_result_src => f_mem_result_src,
      i_wb_rd          => f_wb_rd,
      i_wb_reg_write   => f_wb_reg_write,
      o_forward_a      => f_forward_a,
      o_forward_b      => f_forward_b
    );

  -- The DUTs are combinational. The clock marks test periods in the waveform.
  P_CLK : process
  begin
    s_CLK <= '0';
    wait for gCLK_HPER;
    s_CLK <= '1';
    wait for gCLK_HPER;
  end process P_CLK;

  P_TB : process
  begin
    -- Baseline: no register writes or operand dependencies.
    wait for cCLK_PER;
    assert h_stall_id = '0'
      report "Baseline: expected no stall"
      severity failure;
    assert (f_forward_a = "00") and (f_forward_b = "00")
      report "Baseline: expected both saved ID/EX operands"
      severity failure;

    -- lw x5, 0(x1) in EX, followed by sub x6, x5, x3 in ID.
    h_ex_rd         <= "00101";
    h_ex_reg_write  <= '1';
    h_ex_result_src <= "001";
    h_id_rs1        <= "00101";
    h_id_rs2        <= "00011";
    h_id_uses_rs1   <= '1';
    h_id_uses_rs2   <= '1';
    wait for cCLK_PER;
    assert h_stall_id = '1'
      report "Load-use: expected a stall while the matching load is in EX"
      severity failure;



    -- The load moves to MEM, leaving a bubble in EX. The sub is still in ID.
    h_mem_rd        <= "00101";
    h_mem_reg_write <= '1';
    h_ex_reg_write  <= '0';
    wait for cCLK_PER;
    assert h_stall_id = '0'
      report "Load-use: expected ID to advance once the load reaches MEM"
      severity failure;

    -- The load reaches WB. The dependent sub enters EX.
    f_mem_reg_write <= '0';     -- The bubble is now in MEM.
    f_wb_reg_write  <= '1';
    f_wb_rd         <= "00101"; 
    f_ex_rs1        <= "00101"; 
    f_ex_rs2        <= "00011"; 
    f_ex_uses_rs1   <= '1';
    f_ex_uses_rs2   <= '1';

    wait for cCLK_PER;
    assert (f_forward_a = "01") and (f_forward_b = "00")
    report "Load-use: expected x5 from MEM/WB and x3 from ID/EX"
    severity failure;

    -- add x5, x1, x2 in MEM supplies rs1 of sub x6, x5, x3 in EX.
    f_ex_rs1        <= "00101";
    f_ex_rs2        <= "00011";
    f_ex_uses_rs1   <= '1';
    f_ex_uses_rs2   <= '1';
    f_mem_rd        <= "00101";
    f_mem_reg_write <= '1';
    wait for cCLK_PER;
    assert (f_forward_a = "10") and (f_forward_b = "00")
      report "EX/MEM forwarding: expected rs1 from MEM and rs2 from ID/EX"
      severity failure;

    -- A producer of x3 in WB supplies rs2 while the MEM instruction writes x5.
    f_ex_rs1       <= "00100";
    f_wb_rd        <= "00011";
    f_wb_reg_write <= '1';
    wait for cCLK_PER;
    assert (f_forward_a = "00") and (f_forward_b = "01")
      report "MEM/WB forwarding: expected rs1 from ID/EX and rs2 from WB"
      severity failure;

      -- An instruction in EX writes x1, which the branch needs in ID.
    h_id_needs_operands_in_id <= '1';
    h_mem_reg_write            <= '0';
    h_ex_reg_write           <= '1';
    h_ex_rd                  <= "00001";
    h_id_uses_rs1              <= '1';
    h_id_rs1                   <= "00001";
    wait for cCLK_PER;
    assert h_stall_id = '1'
      report "RAW: expected a stall for a matching producer in EX"
      severity failure;

    -- An instruction in MEM writes x1, which the branch needs in ID.
    h_id_needs_operands_in_id <= '1';
    h_ex_reg_write            <= '0';
    h_mem_reg_write           <= '1';
    h_mem_rd                  <= "00001";
    h_id_uses_rs1              <= '1';
    h_id_rs1                   <= "00001";
    wait for cCLK_PER;
    assert h_stall_id = '1'
      report "RAW: expected a stall for a matching producer in MEM"
      severity failure;

    -- The producer advances to WB. Keep the same consumer in ID.
    h_mem_reg_write <= '0';
    wait for cCLK_PER;
    assert h_stall_id = '0'
      report "RAW: expected the stall to clear when the producer leaves MEM"
      severity failure;

      -- An instruction in EX writes x1, which the branch needs in ID.
      h_id_rs1 <= "00010";
    h_id_needs_operands_in_id <= '1';
    h_mem_reg_write            <= '0';
    h_ex_reg_write           <= '1';
    h_ex_rd                  <= "00001";
    h_id_uses_rs2              <= '1';
    h_id_rs2                   <= "00001";
    wait for cCLK_PER;
    assert h_stall_id = '1'
      report "RAW: expected a stall for a matching producer in EX"
      severity failure;

    -- An instruction in MEM writes x1, which the branch needs in ID.
    h_id_needs_operands_in_id <= '1';
    h_ex_reg_write            <= '0';
    h_mem_reg_write           <= '1';
    h_mem_rd                  <= "00001";
    h_id_uses_rs2              <= '1';
    h_id_rs2                   <= "00001";
    wait for cCLK_PER;
    assert h_stall_id = '1'
      report "RAW: expected a stall for a matching producer in MEM"
      severity failure;

    -- The producer advances to WB. Keep the same consumer in ID.
    h_mem_reg_write <= '0';
    wait for cCLK_PER;
    assert h_stall_id = '0'
      report "RAW: expected the stall to clear when the producer leaves MEM"
      severity failure;

          -- add x5, x1, x2 in MEM supplies rs2 of sub x6, x4, x5 in EX.
    f_ex_rs1          <= "00100"; -- x4
    f_ex_rs2          <= "00101"; -- x5
    f_ex_uses_rs1     <= '1';
    f_ex_uses_rs2     <= '1';
    f_mem_rd          <= "00101"; -- x5
    f_mem_reg_write   <= '1';
    f_mem_result_src  <= "000";  
    f_wb_reg_write    <= '0';     -- Clear the WB writer from the previous test.

    wait for cCLK_PER;
    assert (f_forward_a = "00") and (f_forward_b = "10")
      report "EX/MEM forwarding: expected rs1 from ID/EX and rs2 from MEM"
      severity failure;



    -- WB has an older add that writes x5.
    -- MEM has a newer lw that also writes x5.
    -- The consumer in EX uses x5 as rs1.
    f_ex_rs1          <= "00101"; -- x5
    f_ex_rs2          <= "00011"; -- x3
    f_ex_uses_rs1     <= '1';
    f_ex_uses_rs2     <= '1';

    f_mem_rd          <= "00101"; -- x5
    f_mem_reg_write   <= '1';
    f_mem_result_src  <= "001";   -- Load result

    f_wb_rd           <= "00101"; -- x5
    f_wb_reg_write    <= '1';

    wait for cCLK_PER;
    assert (f_forward_a = "00") and (f_forward_b = "00")
      report "Forwarding: expected the newer MEM load to block the older WB result"
      severity failure;









      -- An instruction in EX writes x0, which should match but not be a hazard
    h_id_needs_operands_in_id <= '1';
    h_mem_reg_write            <= '0';
    h_ex_reg_write           <= '1';
    h_ex_rd                  <= "00000";
    h_id_uses_rs1              <= '1';
    h_id_rs1                   <= "00000";
    wait for cCLK_PER;
    assert h_stall_id = '0'
      report "Match is x0 shouldnt be a failure"
      severity failure;

      -- An instruction in EX writes x0, which should match but not be a hazard
    h_id_needs_operands_in_id <= '1';
    h_mem_reg_write            <= '0';
    h_ex_reg_write           <= '0';
    h_ex_rd                  <= "00001";
    h_id_uses_rs1              <= '1';
    h_id_rs1                   <= "00001";
    wait for cCLK_PER;
    assert h_stall_id = '0'
      report "Reg write is 0 shouldnt be a failure"
      severity failure;

      -- An instruction in EX writes x0, which should match but not be a hazard
    h_id_needs_operands_in_id <= '1';
    h_mem_reg_write            <= '1';
    h_ex_reg_write           <= '0';
    h_ex_rd                  <= "00001";
    h_id_uses_rs1              <= '0';
    h_id_rs1                   <= "00001";
    h_mem_rd      <= "00001"; 
    h_id_uses_rs2 <= '0';    
    wait for cCLK_PER;
    assert h_stall_id = '0'
      report "Id is not using rs1 shouldnt be a failure"
      severity failure;


    -- Start with an ALU result in MEM that forwards to rs2.
    f_ex_rs1         <= "00100"; -- x4
    f_ex_rs2         <= "00101"; -- x5
    f_ex_uses_rs1    <= '1';
    f_ex_uses_rs2    <= '1';
    f_mem_rd         <= "00101";
    f_mem_reg_write  <= '1';
    f_mem_result_src <= "000";
    f_wb_reg_write   <= '0';
    wait for cCLK_PER;
    assert (f_forward_a = "00") and (f_forward_b = "10")
      report "Forwarding setup: expected the MEM ALU result on rs2"
      severity failure;

    -- Matching x0 must not forward, even with the write enabled.
    f_mem_rd <= "00000";
    f_ex_rs2 <= "00000";
    wait for cCLK_PER;
    assert f_forward_b = "00"
      report "Forwarding: expected no forwarding for a match on x0"
      severity failure;

    -- Restore the x5 match and disable the MEM register write.
    f_mem_rd        <= "00101";
    f_ex_rs2        <= "00101";
    f_mem_reg_write <= '0';
    wait for cCLK_PER;
    assert f_forward_b = "00"
      report "Forwarding: expected no forwarding with the MEM write disabled"
      severity failure;

    -- Re-enable the MEM write but mark the matching rs2 field unused.
    f_mem_reg_write <= '1';
    f_ex_uses_rs2   <= '0';
    wait for cCLK_PER;
    assert f_forward_b = "00"
      report "Forwarding: expected no forwarding for an unused rs2"
      severity failure;

    -- The EX consumer uses x5 from MEM and x3 from WB in the same cycle.
    f_ex_rs1       <= "00101"; -- x5
    f_ex_rs2       <= "00011"; -- x3
    f_ex_uses_rs2  <= '1';
    f_wb_rd        <= "00011";
    f_wb_reg_write <= '1';
    wait for cCLK_PER;
    assert (f_forward_a = "10") and (f_forward_b = "01")
      report "Forwarding: expected rs1 from MEM and rs2 from WB in the same cycle"
      severity failure;

    report "Hazard and forwarding tests passed" severity note;
    wait;
  end process P_TB;
end architecture behavior;
