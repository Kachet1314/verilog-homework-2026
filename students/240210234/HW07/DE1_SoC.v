// HW07 顶层：按键控制档位 0 -> 1 -> 2 -> 0 循环
// 档位 0：数码管显示 0，LED 熄灭
// 档位 1：数码管显示 1，LED 以 1Hz 节拍闪烁
// 档位 2：数码管显示 2，LED 以 2Hz 节拍闪烁
module DE1_SoC(CLOCK_50, CLOCK_500Hz, KEY_N, LEDR, HEX0_N, HEX1_N, HEX2_N, HEX3_N, HEX4_N, HEX5_N);
    input  wire        CLOCK_50;
    input  wire        CLOCK_500Hz;
    input  wire [3:0]  KEY_N;
    output wire [9:0]  LEDR;
    output wire [6:0]  HEX0_N;
    output wire [6:0]  HEX1_N;
    output wire [6:0]  HEX2_N;
    output wire [6:0]  HEX3_N;
    output wire [6:0]  HEX4_N;
    output wire [6:0]  HEX5_N;

    // 上电复位：计数若干个 50MHz 时钟后释放复位
    reg [3:0] por_cnt;
    reg       por_done;
    initial begin
        por_cnt  = 4'd0;
        por_done = 1'b0;
    end
    always @(posedge CLOCK_50) begin
        if(!por_done) begin
            if(por_cnt == 4'd15)
                por_done = 1'b1;
            else
                por_cnt <= por_cnt + 1'b1;
        end
    end

    // 按键同步沿检测：KEY_N[0] 低有效，两级同步后检出 1 -> 0 下降沿，输出单周期脉冲
    reg  key_sync1, key_sync2, key_press_reg;
    wire key_press;
    always @(posedge CLOCK_50) begin
        key_sync1   <= KEY_N[0];
        key_sync2   <= key_sync1;
        key_press_reg <= key_sync2 & (!key_sync1);
    end
    assign key_press = key_press_reg;

    // CD4017 档位计数：按键脉冲沿驱动计数；计到 3 自动回 0，形成 0 -> 1 -> 2 循环
    wire [9:0] q;
    wire       cout;
    wire       rst4017;
    assign rst4017 = (!por_done) | q[3];
    cd4017 u_4017(key_press_reg, rst4017, 1'b0, cout, q);

    // 档位独热译码
    wire st0, st1, st2;
    assign st0 = q[0];
    assign st1 = q[1];
    assign st2 = q[2];
    wire [1:0] state;
    assign state = st2 ? 2'd2 : (st1 ? 2'd1 : 2'd0);

    // 复用 clk_gen_o 激励模块
    wire gen_clk;
    clk_gen_o u_gen(8'd50, 8'd200, gen_clk);

    // 数码管段码（高有效）
    wire a, b, c, d, e, f, g;
    cd4511 u_4511(state[0], state[1], 1'b0, 1'b0, a, b, c, d, e, f, g);

    // 数码管低有效，段码取反送出；其余数码管熄灭
    assign HEX0_N = ~{a, b, c, d, e, f, g};
    assign HEX1_N = 7'b1111111;
    assign HEX2_N = 7'b1111111;
    assign HEX3_N = 7'b1111111;
    assign HEX4_N = 7'b1111111;
    assign HEX5_N = 7'b1111111;

    // 500Hz 慢时钟分频：b1 为 1Hz（250 个周期翻转一次），b2 为 2Hz（125 个周期翻转一次）
    reg [7:0] c1, c2;
    reg       b1, b2;
    initial begin
        c1 = 8'd0;
        c2 = 8'd0;
        b1 = 1'b0;
        b2 = 1'b0;
    end
    always @(posedge CLOCK_500Hz) begin
        if(c1 == 8'd249) begin c1 <= 8'd0; b1 <= ~b1; end
        else c1 <= c1 + 1'b1;
        if(c2 == 8'd124) begin c2 <= 8'd0; b2 <= ~b2; end
        else c2 <= c2 + 1'b1;
    end

    // LED 选通：档位 0 灭，档位 1 闪 b1，档位 2 闪 b2
    wire led_on;
    assign led_on = st0 ? 1'b0 : (st1 ? b1 : b2);
    assign LEDR = {9'b000000000, led_on};

endmodule
