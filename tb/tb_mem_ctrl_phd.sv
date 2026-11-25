//================================================================
// TESTBENCH: Controlador de memoria & Gerador de burst
//----------------------------------------------------------------
// Autor: Lucas Farias Martins
// Email: lucas.martins@ee.ufcg.edu.br
// Data:  15-10-2026
//================================================================

module tb_memory_ctrl;

    parameter int  MAX_SIZE = 4;
    parameter int  ADDR_W   = 9;
    parameter int  DATA_W   = 32;

    parameter time CORE_CLOCK = 2ns;   // 500 MHz
    parameter time SYS_CLOCK  = 8ns;   // 125 MHz
    parameter time TIME_OUT   = 1us;
    parameter time SETUP_TIME = 1ns;

    logic              sys_clk;
    logic              core_clk;
    logic              rstn;
    logic              enb_i;
    logic [DATA_W-1:0] rdata_o;

    //====================================================
    //  DUT instance
    //====================================================
    memory_ctrl_phd #(
        .MAX_SIZE    ( MAX_SIZE ),
        .ADDR_W      ( ADDR_W   ),
        .DATA_W      ( DATA_W   )
    ) DUT (
        .sys_clk     ( sys_clk  ),
        .core_clk    ( core_clk ),
        .rstn        ( rstn     ),
        .enb_i       ( enb_i    ),
        .rdata_o     ( rdata_o  )
    );

    //====================================================
    //  Effective Test
    //====================================================
    initial begin

        $display("\n");
        $display("===========================================================================");
        $display("    ___ _                    _   __  __                   _                ");
        $display("   | _ \\ |_  __ _ ___ ___ __| | |  \\/  |___ _ __  ___ _ _(_)___ ___      ");
        $display("   |  _/ ' \\/ _` (_-</ -_) _` | | |\\/| / -_) '  \\/ _ \\ '_| / -_|_-<    ");
        $display("   |_| |_||_\\__,_/__/\\___\\__,_| |_|  |_\\___|_|_|_\\___/_| |_\\___/__/  ");
        $display("===========================================================================");
        $display("\n");
                                        
        repeat(2) @(negedge core_clk); 
        rstn = 1;

        repeat(5) @(negedge core_clk); 
        #(SETUP_TIME) enb_i  = 1;

        // repeat(1) @(negedge clk); 
        // enb_i = 0;

    end

    //====================================================
    //  Clock/Reset Generation & Timeout Handler
    //====================================================
    initial begin 
        rstn  = 0;    sys_clk  = 0;
        enb_i = 0;    core_clk = 0;
    end

    always #(SYS_CLOCK)  sys_clk  = ~sys_clk;
    always #(CORE_CLOCK) core_clk = ~core_clk;

    initial begin
        #(TIME_OUT) $finish(1);
    end

endmodule