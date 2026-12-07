//================================================================
// TESTBENCH: Controlador de memoria & Gerador de burst
//----------------------------------------------------------------
// Autor: Lucas Farias Martins
// Email: lucas.martins@ee.ufcg.edu.br
// Data:  15-10-2026
//================================================================

module tb_phased_mult;

    parameter int  MAX_SIZE = 4;
    parameter int  ADDR_W   = 11;
    parameter int  DATA_W   = 8;

    parameter time CORE_CLOCK = 2ns;   // 500 MHz
    parameter time SYS_CLOCK  = 8ns;   // 125 MHz
    parameter time TIME_OUT   = 4us;   // Max simulation time
    parameter time SETUP_SYS  = 4ns;
    parameter time HOLD_SYS   = 3ns;
    parameter time SETUP_CORE = 1ns;
    parameter time HOLD_CORE  = 1ns;

    parameter ADDR0_INIT = 'h000; // ate 1FFh
    parameter ADDR1_INIT = 'h200; // ate 3FFh
    parameter ADDR2_INIT = 'h400; // ate 5FFh
    parameter ADDR3_INIT = 'h600; // ate 7FFh

    logic              sys_clk;
    logic              core_clk;
    logic              rstn;
    logic              enb_i;
    logic              mode_i;
    logic              we_i;
    logic [ADDR_W-1:0] addr_incr;
    logic [DATA_W*2-1:0] mult_o;

    logic [ADDR_W-1:0] addr_0_i;
    logic [DATA_W-1:0] wdata_0_i;
    logic [DATA_W-1:0] rdata_0_o;
    logic              vld_0_o;

    logic [ADDR_W-1:0] addr_1_i;
    logic [DATA_W-1:0] wdata_1_i;
    logic [DATA_W-1:0] rdata_1_o;
    logic              vld_1_o;

    //====================================================
    //  Memory Subsystem 0
    //====================================================
    memory_ctrl_phd #(
        .MAX_SIZE    ( MAX_SIZE   ),
        .ADDR_W      ( ADDR_W     ),
        .DATA_W      ( DATA_W     )
    ) subsys_0 (
        .sys_clk     ( sys_clk    ),
        .core_clk    ( core_clk   ),
        .rstn        ( rstn       ),
        .enb_i       ( enb_i      ),
        .mode_i      ( mode_i     ),
        .we_i        ( we_i       ),
        .addr_i      ( addr_0_i   ),
        .wdata_i     ( wdata_0_i  ),
        .rdata_o     ( rdata_0_o  ),
        .vld_o       ( vld_0_o    ) 
    );

    //====================================================
    //  Memory Subsystem 1
    //====================================================
    memory_ctrl_phd #(
        .MAX_SIZE    ( MAX_SIZE   ),
        .ADDR_W      ( ADDR_W     ),
        .DATA_W      ( DATA_W     )
    ) subsys_1 (
        .sys_clk     ( sys_clk    ),
        .core_clk    ( core_clk   ),
        .rstn        ( rstn       ),
        .enb_i       ( enb_i      ),
        .mode_i      ( mode_i     ),
        .we_i        ( we_i       ),
        .addr_i      ( addr_1_i   ),
        .wdata_i     ( wdata_1_i  ),
        .rdata_o     ( rdata_1_o  ),
        .vld_o       ( vld_1_o    ) 
    );


    //====================================================
    //  Multiplication module: Booth algo.
    //====================================================
    assign mult_vld_i = vld_0_o && vld_1_o;

    booth_radix4 u_booth (
        .clk         ( core_clk     ),
        .rst_n       ( rstn         ),
        .valid_in    ( mult_vld_i   ),
        .valid_out   ( mult_vld_o   ),
        .a           ( rdata_0_o    ),
        .b           ( rdata_1_o    ),
        .p           ( mult_o       )
    );

    //====================================================
    //  Effective Test
    //====================================================
    initial begin

        $display("\n");
        $display("===========================================================================");
        $display("     ___ _                    _     _     __  __      _ _                  ");
        $display("    | _ \\ |_  __ _ ___ ___ __| |  _| |_  |  \\/  |_  _| | |_              ");
        $display("    |  _/ ' \\/ _` (_-</ -_) _` | |_   _| | |\\/| | || | |  _|             ");
        $display("    |_| |_||_\\__,_/__/\\___\\__,_|   |_|   |_|  |_|\\_,_|_|\\__|          ");
        $display("===========================================================================");
        $display("\n");

                                                         
        repeat(2) @(negedge core_clk);  rstn = 1;
        repeat(2) @(negedge core_clk); 

        //-------------------------------------------
        //  Writing with setup/hold
        //-------------------------------------------
        write_rotine( ADDR0_INIT, 0, 32 );
        write_rotine( ADDR1_INIT, 1, 32 );
        write_rotine( ADDR2_INIT, 2, 32 );
        write_rotine( ADDR3_INIT, 3, 32 );

        //-------------------------------------------
        //  Starts Reading
        //-------------------------------------------
        repeat(5) @(negedge core_clk); 
        #(SETUP_CORE) 
        enb_i  = 1;
        mode_i = 1;
        we_i   = 1;

        read_rotine( ADDR0_INIT, 16 );
        read_rotine( ADDR1_INIT, 16 );
        read_rotine( ADDR2_INIT, 16 );
        read_rotine( ADDR3_INIT, 16 );

    end

    task write_rotine (
        input logic [ADDR_W-1:0] addr_base,
        input int init_incr,
        input int num_writes
    );
        addr_0_i = 0; 
        addr_1_i = 0;
        addr_incr = 0;
        $display("\n");
        repeat(num_writes) begin 
            @(negedge sys_clk); 
            #(SETUP_SYS) 
            we_i = 0;
            addr_0_i = addr_base + addr_incr; 
            addr_1_i = addr_base + addr_incr; 
            wdata_0_i = addr_0_i[8:0]*4 + init_incr;
            wdata_1_i = addr_1_i[8:0]*4 + init_incr;  
            @(posedge sys_clk); 
            #(HOLD_SYS)
            we_i = 1;
            addr_incr += 1;
            wdata_0_i = '1;
            wdata_1_i = '1;
        end
    endtask

    task read_rotine (
        input logic [ADDR_W-1:0] addr_base,
        input int num_reads
    );
        addr_incr = 0;
        repeat(num_reads) begin 
            addr_0_i  = addr_base + addr_incr;
            addr_1_i  = addr_base + addr_incr;
            @(posedge sys_clk);
            addr_incr += 1;
            @(negedge core_clk);
        end
    endtask

    //====================================================
    //  Clock/Reset Generation & Timeout Handler
    //====================================================
    initial begin 
        enb_i     = 0;   sys_clk  = 0;   
        mode_i    = 0;   core_clk = 0;   
        we_i      = 1;   rstn     = 0;
        addr_incr = '0;

        wdata_0_i = '1;  addr_0_i = '0;
        wdata_1_i = '1;  addr_1_i = '0; 
    end

    always #(SYS_CLOCK)  sys_clk  = ~sys_clk;
    always #(CORE_CLOCK) core_clk = ~core_clk;

    initial begin
        #(TIME_OUT) $finish(1);
    end

endmodule