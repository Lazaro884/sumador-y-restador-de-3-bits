`default_nettype none

module tt_um_SumadorRestador (                                 // Nombre del modulo (debe coincidir con info.yaml)
    input  wire [7:0] ui_in,                                   // Entradas dedicadas
    output wire [7:0] uo_out,                                  // Salidas dedicadas
    input  wire [7:0] uio_in,                                  // IOs: camino de entrada
    output wire [7:0] uio_out,                                 // IOs: camino de salida
    output wire [7:0] uio_oe,                                  // IOs: 0 = entrada, 1 = salida
    input  wire       ena,                                     // Siempre 1 con energia (se ignora)
    input  wire       clk,                                     // Reloj (antes CLK100MHZ)
    input  wire       rst_n                                    // Reset activo en bajo
);                                                             // Fin de la lista de puertos del modulo

    // 0. Mapa de pines: aqui se conectan las senales de tu circuito a la plantilla
    wire [3:0] A   = ui_in[3:0];                               // Operando A  (antes sw[3:0])
    wire [3:0] B   = ui_in[7:4];                               // Operando B  (antes sw[7:4])
    wire       Cin = uio_in[4];                                // Acarreo/prestamo (antes sw[8])
    wire       M   = uio_in[5];                                // Modo: 0 = Suma, 1 = Resta (antes sw[9])

    reg [6:0] seg;                                             // Segmentos {g,f,e,d,c,b,a}, activos en 0 (antes output reg)
    reg [3:0] an;                                              // Anodos, activos en 0 (antes output reg)

    assign uo_out[6:0]  = seg;                                 // Segmentos salen por uo_out[6:0]
    assign uo_out[7]    = 1'b0;                                // Pin sobrante: a 0
    assign uio_out[3:0] = an;                                  // Anodos salen por uio[3:0]
    assign uio_out[7:4] = 4'b0000;                             // uio[7:4] son entradas: salida en 0
    assign uio_oe       = 8'b0000_1111;                        // uio[3:0] = salida, uio[7:4] = entrada

    wire _unused = &{ena, uio_in[7:6], uio_in[3:0], 1'b0};     // Entradas sin usar (evita warnings)


    // 1. Operación aritmética y extracción de signo/magnitud
    wire signed [5:0] res = (M == 0) ? (A + B + Cin) : (A - B - Cin); // Calcula suma o resta según M en un bus de 6 bits con signo (-16 a +31)
    wire              neg = res[5];                        // Extrae el bit más significativo (bit 5) que indica si el resultado es negativo (1 = negativo)
    wire        [4:0] mag = neg ? -res : res;              // Si es negativo aplica complemento a 2 (-res) para obtener el valor absoluto positivo (0 a 31)

    // 2. Decodificador de magnitud (0 a 31) a dos dígitos de 7 segmentos
    reg [13:0] digitos;                                    // Registro de 14 bits que almacena juntos los segmentos de Decenas [13:7] y Unidades [6:0]
    always @(*) begin                                      // Bloque combinacional que se actualiza cada vez que cambia el valor de 'mag'
        case (mag)                                         // Evalúa la magnitud positiva del resultado para asignar su representación visual
            //            Decenas  Unidades  ({g,f,e,d,c,b,a}) // Comentario guía: 0 enciende el segmento, 1 lo apaga
            5'd0:  digitos = 14'b1000000_1000000;          // Muestra "00" en el display
            5'd1:  digitos = 14'b1000000_1111001;          // Muestra "01" en el display
            5'd2:  digitos = 14'b1000000_0100100;          // Muestra "02" en el display
            5'd3:  digitos = 14'b1000000_0110000;          // Muestra "03" en el display
            5'd4:  digitos = 14'b1000000_0011001;          // Muestra "04" en el display
            5'd5:  digitos = 14'b1000000_0010010;          // Muestra "05" en el display
            5'd6:  digitos = 14'b1000000_0000010;          // Muestra "06" en el display
            5'd7:  digitos = 14'b1000000_1111000;          // Muestra "07" en el display
            5'd8:  digitos = 14'b1000000_0000000;          // Muestra "08" en el display
            5'd9:  digitos = 14'b1000000_0010000;          // Muestra "09" en el display
            5'd10: digitos = 14'b1111001_1000000;          // Muestra "10" en el display
            5'd11: digitos = 14'b1111001_1111001;          // Muestra "11" en el display
            5'd12: digitos = 14'b1111001_0100100;          // Muestra "12" en el display
            5'd13: digitos = 14'b1111001_0110000;          // Muestra "13" en el display
            5'd14: digitos = 14'b1111001_0011001;          // Muestra "14" en el display
            5'd15: digitos = 14'b1111001_0010010;          // Muestra "15" en el display
            5'd16: digitos = 14'b1111001_0000010;          // Muestra "16" en el display
            5'd17: digitos = 14'b1111001_1111000;          // Muestra "17" en el display
            5'd18: digitos = 14'b1111001_0000000;          // Muestra "18" en el display
            5'd19: digitos = 14'b1111001_0010000;          // Muestra "19" en el display
            5'd20: digitos = 14'b0100100_1000000;          // Muestra "20" en el display
            5'd21: digitos = 14'b0100100_1111001;          // Muestra "21" en el display
            5'd22: digitos = 14'b0100100_0100100;          // Muestra "22" en el display
            5'd23: digitos = 14'b0100100_0110000;          // Muestra "23" en el display
            5'd24: digitos = 14'b0100100_0011001;          // Muestra "24" en el display
            5'd25: digitos = 14'b0100100_0010010;          // Muestra "25" en el display
            5'd26: digitos = 14'b0100100_0000010;          // Muestra "26" en el display
            5'd27: digitos = 14'b0100100_1111000;          // Muestra "27" en el display
            5'd28: digitos = 14'b0100100_0000000;          // Muestra "28" en el display
            5'd29: digitos = 14'b0100100_0010000;          // Muestra "29" en el display
            5'd30: digitos = 14'b0110000_1000000;          // Muestra "30" en el display
            5'd31: digitos = 14'b0110000_1111001;          // Muestra "31" en el display
            default: digitos = 14'b1111111_1111111;        // Caso por defecto: apaga todos los segmentos de ambos dígitos
        endcase                                            // Fin de la estructura de selección case
    end                                                    // Fin del bloque combinacional del decodificador

    // 3. Contador para multiplexado de los 4 dígitos del display
    reg [15:0] cont;                                       // Contador de 16 bits (sin valor inicial: se reinicia con rst_n)
    always @(posedge clk) begin                            // Bloque secuencial en cada flanco de subida de clk
        if (!rst_n) cont <= 16'd0;                         // Reset: el contador vuelve a 0
        else        cont <= cont + 1'b1;                   // Incrementa el contador en cada ciclo de reloj
    end                                                    // Fin del bloque secuencial del contador

    // 4. Multiplexor que alterna qué dígito se enciende en cada instante
    always @(*) begin                                      // Bloque combinacional que selecciona el ánodo y los segmentos según el contador
        case (cont[15:14])                                 // Toma los 2 bits más significativos del contador (4 estados posibles: 00, 01, 10, 11)
            2'b00: begin                                   // Primer estado de tiempo: turno del dígito de la derecha (Unidades)
                an  = 4'b1110;                             // Pone en 0 el bit 0 para encender únicamente el ánodo 0 (an[0])
                seg = digitos[6:0];                        // Envía a los cátodos los 7 segmentos correspondientes a las Unidades
            end                                            // Fin del estado 00
            2'b01: begin                                   // Segundo estado de tiempo: turno del dígito centro-derecha (Decenas)
                an  = 4'b1101;                             // Pone en 0 el bit 1 para encender únicamente el ánodo 1 (an[1])
                seg = digitos[13:7];                       // Envía a los cátodos los 7 segmentos correspondientes a las Decenas
            end                                            // Fin del estado 01
            2'b10: begin                                   // Tercer estado de tiempo: turno del dígito centro-izquierda (Signo negativo)
                an  = 4'b1011;                             // Pone en 0 el bit 2 para encender únicamente el ánodo 2 (an[2])
                seg = neg ? 7'b0111111 : 7'b1111111;       // Si 'neg' es 1 enciende solo el segmento central 'g' ('-'); si es 0 lo deja apagado
            end                                            // Fin del estado 10
            default: begin                                 // Cuarto estado de tiempo (2'b11): turno del dígito de la izquierda (an[3])
                an  = 4'b1111;                             // Mantiene todos los ánodos en 1 (apagados) ya que este cuarto dígito no se usa
                seg = 7'b1111111;                          // Mantiene todos los segmentos apagados por seguridad
            end                                            // Fin del estado por defecto
        endcase                                            // Fin del selector de multiplexado
    end                                                    // Fin del bloque combinacional de salida

endmodule                                                  // Fin del módulo principal
