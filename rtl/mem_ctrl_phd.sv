//================================================================
// Controlador de SRAM com Defasagem do Clock do Sistema
//  - Gera um stream de dados sys_clk -> core_clk
//----------------------------------------------------------------
// Autor: Lucas Farias Martins
// Email: lucas.martins@ee.ufcg.edu.br
// Data:  25-11-2026
//================================================================

module memory_ctrl_phd #(
    parameter int  MAX_SIZE = 4,
    parameter int  ADDR_W   = 9,
    parameter int  DATA_W   = 32
)(
    input  logic              sys_clk,
    input  logic              core_clk,
    input  logic              rstn,
    input  logic              enb_i,
    output logic [DATA_W-1:0] rdata_o
);

    //==========================================================
    //  Internos
    //==========================================================
    logic [MAX_SIZE-1:0] req;
    logic [MAX_SIZE-1:0] we;
    logic [MAX_SIZE-1:0] clk_phased;
    logic [ADDR_W-1:0]   addr;
    logic [DATA_W-1:0]   wdata [MAX_SIZE];
    logic [DATA_W-1:0]   rdata [MAX_SIZE];
    
    logic delay;

    typedef enum logic [2:0] { IDLE_REQ, REQ0, REQ1, REQ2, REQ3 }       state_req;
    typedef enum logic [2:0] { IDLE_RSP, GET0, GET1, GET2, GET3, WAIT } state_rsp;
    typedef enum logic [2:0] { IDLE_DLY, DS0,  DS1,  DS2,  DS3,  WORK } state_dly;
    
    state_req CS_REQ, NS_REQ; 
    state_rsp CS_RSP, NS_RSP; 
    state_dly CS_DLY, NS_DLY; 

    //==========================================================
    //  Write Data Assignment
    //==========================================================
    generate
    for (genvar l = 0; l < MAX_SIZE; l++) begin
        always_ff @(posedge core_clk or negedge rstn) begin : wdata_gen
            if (!rstn)           
                wdata[l] <= '0;
            else if(req[MAX_SIZE-1]) 
                wdata[l] <= '0;
        end
    end
    endgenerate

    //==========================================================
    //  Address Generator
    //==========================================================
    always_ff @(posedge sys_clk or negedge rstn) begin : addr_gen
        if (!rstn) 
            addr <= '0;
        else if (enb_i)
            addr <= addr + 1;
    end

    //==========================================================
    //  Defasagem do clock lento (sys_clk)
    //==========================================================
    always_ff @(posedge core_clk or negedge rstn) begin : clk_phasing
        if (!rstn)           
            clk_phased <= '0;
        else begin 
            clk_phased[0] <= sys_clk;
            clk_phased[1] <= clk_phased[0];
            clk_phased[2] <= clk_phased[1];
            clk_phased[3] <= clk_phased[2];
        end
    end

    //==========================================================
    //  Maquina de estados para REQUISICAO (req) 
    //==========================================================
    always_ff @(posedge core_clk or negedge rstn) begin
        if (!rstn) CS_REQ <= IDLE_REQ;
        else       CS_REQ <= NS_REQ;
    end

    always_comb begin
        case (CS_REQ)
            IDLE_REQ: NS_REQ = (enb_i) ? REQ0 : IDLE_REQ;
            REQ0:     NS_REQ = (enb_i) ? REQ1 : IDLE_REQ;
            REQ1:     NS_REQ = (enb_i) ? REQ2 : IDLE_REQ;
            REQ2:     NS_REQ = (enb_i) ? REQ3 : IDLE_REQ;
            REQ3:     NS_REQ = (enb_i) ? REQ0 : IDLE_REQ;
            default:  NS_REQ = IDLE_REQ;
        endcase
    end

    always_comb begin
        req[0] = ~(CS_REQ == REQ0 || CS_REQ == REQ1); 
        req[1] = ~(CS_REQ == REQ1 || CS_REQ == REQ2); 
        req[2] = ~(CS_REQ == REQ2 || CS_REQ == REQ3); 
        req[3] = ~(CS_REQ == REQ3 || CS_REQ == REQ0 && CS_RSP != WAIT) ; 
    end

    assign we = '1;  // só leitura por enquanto
    // always_comb we = (CS_REQ != IDLE_REQ);
    
    //==========================================================
    //  Maquina de estados para RESPOSTA (rsp) 
    //==========================================================
    always_ff @(posedge core_clk or negedge rstn) begin
        if (!rstn) CS_RSP <= IDLE_RSP;
        else       CS_RSP <= NS_RSP;
    end

    always_comb begin
        case (CS_RSP)
            IDLE_RSP: NS_RSP = (enb_i) ? WAIT : IDLE_RSP;
            GET0:     NS_RSP = (enb_i) ? GET1 : IDLE_RSP;
            GET1:     NS_RSP = (enb_i) ? GET2 : IDLE_RSP;
            GET2:     NS_RSP = (enb_i) ? GET3 : IDLE_RSP;
            GET3:     NS_RSP = (enb_i) ? GET0 : IDLE_RSP;
            WAIT:     NS_RSP = (delay) ? GET0 : WAIT;
            default:  NS_RSP = IDLE_RSP;
        endcase
    end  

    //==========================================================
    //  Maquina de estados para DELAY INICIAL (dly) 
    //==========================================================
    always_comb delay = (NS_DLY==WORK);

    always_ff @(posedge core_clk or negedge rstn) begin
        if (!rstn) CS_DLY <= IDLE_DLY;
        else       CS_DLY <= NS_DLY;
    end

    always_comb begin
        case (CS_DLY)
            IDLE_DLY: NS_DLY = (enb_i) ? DS0 : IDLE_DLY;
            DS0:      NS_DLY = DS1;
            DS1:      NS_DLY = DS2;
            DS2:      NS_DLY = DS3;
            DS3:      NS_DLY = WORK;
            WORK:     NS_DLY = (~enb_i) ? IDLE_DLY : WORK;
            default:  NS_DLY = IDLE_DLY;
        endcase
    end  

    //===================================================
    //  Arranjo das Memoria
    //===================================================
    generate
    for (genvar j=0; j<MAX_SIZE; j++) begin : mem_gen
        sram_32x512_1rw u_mem (
            .clk0  ( clk_phased[j] ),
            .csb0  ( req[j]        ),
            .web0  ( we[j]         ),
            .addr0 ( addr          ),
            .din0  ( wdata[j]      ),
            .dout0 ( rdata[j]      ) 
        );
    end
    endgenerate

    //===================================================
    //  Dado de Leitura Valido
    //===================================================
    always_comb begin
        case (CS_RSP)
            GET0:    rdata_o = rdata[0];
            GET1:    rdata_o = rdata[1];
            GET2:    rdata_o = rdata[2];
            GET3:    rdata_o = rdata[3];
            default: rdata_o = '1;
        endcase
    end

endmodule