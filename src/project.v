`default_nettype none
`timescale 1ns/1ps

module tt_um_SumadorRestador (
    input  wire [7:0] ui_in,
    output wire [7:0] uo_out,
    input  wire [7:0] uio_in,
    output wire [7:0] uio_out,
    output wire [7:0] uio_oe,
    input  wire       ena,
    input  wire       clk,
    input  wire       rst_n
);
    // Ajusta al reloj real del harness.
    parameter integer CLK_HZ  = 100_000_000;
    parameter integer SCAN_HZ = 1_000;

    localparam integer DIV_RAW = CLK_HZ / (4 * SCAN_HZ);
    localparam integer DIV     = (DIV_RAW > 1) ? DIV_RAW : 1;
    localparam [31:0] DIV_U    = DIV;

    // Segmentos activos en 0, orden {g,f,e,d,c,b,a}.
    localparam [6:0] SEG_0     = 7'b1000000,
                     SEG_1     = 7'b1111001,
                     SEG_2     = 7'b0100100,
                     SEG_3     = 7'b0110000,
                     SEG_4     = 7'b0011001,
                     SEG_5     = 7'b0010010,
                     SEG_6     = 7'b0000010,
                     SEG_7     = 7'b1111000,
                     SEG_8     = 7'b0000000,
                     SEG_9     = 7'b0010000,
                     SEG_BLANK = 7'b1111111,
                     SEG_MINUS = 7'b0111111;

    localparam [3:0] AN_OFF = 4'b1111;

    function [6:0] seg7;
        input [3:0] d;
        begin
            case (d)
                4'd0: seg7 = SEG_0;
                4'd1: seg7 = SEG_1;
                4'd2: seg7 = SEG_2;
                4'd3: seg7 = SEG_3;
                4'd4: seg7 = SEG_4;
                4'd5: seg7 = SEG_5;
                4'd6: seg7 = SEG_6;
                4'd7: seg7 = SEG_7;
                4'd8: seg7 = SEG_8;
                4'd9: seg7 = SEG_9;
                default: seg7 = SEG_BLANK;   // 10..15 -> apagado
            endcase
        end
    endfunction

    // --- Entradas asíncronas -> 2 FF ---
    reg [7:0] ui_r1, ui_r2;
    reg [1:0] ctrl_r1, ctrl_r2;          // uio_in[5:4] = {M, Cin}

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            ui_r1   <= 8'd0; ui_r2   <= 8'd0;
            ctrl_r1 <= 2'd0; ctrl_r2 <= 2'd0;
        end else begin
            ui_r1   <= ui_in;         ui_r2   <= ui_r1;
            ctrl_r1 <= uio_in[5:4];  ctrl_r2 <= ctrl_r1;
        end
    end

    wire [3:0] A   = ui_r2[3:0];
    wire [3:0] B   = ui_r2[7:4];
    wire       Cin = ctrl_r2[0];
    wire       M   = ctrl_r2[1];

    // --- Aritmética con signo y ancho explícitos ---
    wire signed [5:0] a_s = $signed({2'b00, A});
    wire signed [5:0] b_s = $signed({2'b00, B});
    wire signed [5:0] c_s = $signed({5'b0, Cin});

    wire signed [5:0] res = M ? (a_s - b_s - c_s)   // resta con borrow-in
                              : (a_s + b_s + c_s);  // suma con carry-in

    wire              neg     = res[5];
    wire signed [5:0] abs_res = neg ? -res : res;
    wire [4:0]        mag     = abs_res[4:0];       // 0..31

    // --- Decenas / unidades sin divisor ---
    reg [3:0] dec;
    reg [4:0] uni5;

    always @(*) begin
        if      (mag >= 5'd30) begin dec = 4'd3; uni5 = mag - 5'd30; end
        else if (mag >= 5'd20) begin dec = 4'd2; uni5 = mag - 5'd20; end
        else if (mag >= 5'd10) begin dec = 4'd1; uni5 = mag - 5'd10; end
        else                   begin dec = 4'd0; uni5 = mag;          end
    end

    wire [3:0] uni     = uni5[3:0];
    wire [6:0] seg_uni = seg7(uni);
    wire [6:0] seg_dec = seg7(dec);

    // --- Refresco: 4 slots por frame a SCAN_HZ ---
    reg [31:0] div_cnt;
    reg [1:0]  sel;

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            div_cnt <= 32'd0;
            sel     <= 2'd0;
        end else if (div_cnt == DIV_U - 32'd1) begin
            div_cnt <= 32'd0;
            sel     <= sel + 2'd1;      // 00 -> 01 -> 10 -> 11 -> 00
        end else begin
            div_cnt <= div_cnt + 32'd1;
        end
    end

    // --- Mux registrado: sin glitches y apagado en reset ---
    reg [6:0] seg;
    reg [3:0] an;

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            an  <= AN_OFF;
            seg <= SEG_BLANK;
        end else begin
            case (sel)
                2'b00:   begin an <= 4'b1110; seg <= seg_uni; end
                2'b01:   begin an <= 4'b1101; seg <= seg_dec; end
                2'b10:   begin an <= 4'b1011; seg <= neg ? SEG_MINUS : SEG_BLANK; end
                default: begin an <= AN_OFF;   seg <= SEG_BLANK; end
            endcase
        end
    end

    // --- Mapa de pines TinyTapeout ---
    assign uo_out[6:0]  = seg;
    assign uo_out[7]    = 1'b0;
    assign uio_out[3:0] = an;
    assign uio_out[7:4] = 4'h0;
    assign uio_oe       = 8'h0F;   // uio[3:0] salida, uio[7:4] entrada

    // Idiom TT: 1'b0 deja _unused constante tras elaboración.
    // uio_in[3:0] son salidas nuestras; se listan solo para el linter.
    wire _unused = &{ena, uio_in[7:6], uio_in[3:0], 1'b0};

endmodule
`default_nettype wire                                         // Fin del selector de multiplexado
    end                                                    // Fin del bloque combinacional de salida

endmodule                                                  // Fin del módulo principal
