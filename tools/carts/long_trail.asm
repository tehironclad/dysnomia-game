; LONG TRAIL: an original trail-journey cartridge for the Folklore CPU (Phase 9 WP 9.11).
; Ours, not the author's and not any existing game: in the spirit of her note that her Yul 6502
; runs a trail game (2026-06-07). Steer a wagon between three ruts (up / down); rocks roll in from
; the right; every step west is a mile, and miles are the score. Hit a rock and the journey ends (BRK).
; Uses the cabinet's I/O page: $E200 input, $E201 frame counter, $E202-3 score, $E204 seed.
; Zero page: $10 lane, $11 previous input, $12 last frame, $13 frames to next step, $14 step length,
;            $15 steps to next rock, $16 rng, $20-$22 rock column per lane ($FF none),
;            $F6 lane loop, $F7 row loop, $F8 pressed, $FA pattern offset, $FB/$FC pointer.
start:  LDA $E204
        ORA #1
        STA $16
        LDA #1
        STA $10
        LDA #$FF
        STA $20
        STA $21
        STA $22
        LDA #12
        STA $14
        STA $13
        LDA #2
        STA $15
        LDA #0
        STA $11
        STA $E202
        STA $E203
        LDA $E201
        STA $12
        LDA #$FF
        LDX #7
bd:     STA $E078,X
        STA $E1C0,X
        DEX
        BPL bd
        JSR draw
main:   LDA $E201
        CMP $12
        BEQ main
        STA $12
        LDA $11
        EOR #$FF
        STA $F8
        LDA $E200
        STA $11
        AND $F8
        STA $F8
        AND #$04
        BEQ noup
        LDA $10
        BEQ noup
        DEC $10
        JSR moved
noup:   LDA $F8
        AND #$08
        BEQ nodn
        LDA $10
        CMP #2
        BEQ nodn
        INC $10
        JSR moved
nodn:   DEC $13
        BNE main
        LDA $14
        STA $13
        JSR stepw
        JMP main
moved:  JSR draw
        JSR hit
        RTS
hit:    LDX $10
        LDA $20,X
        CMP #1
        BNE nh
        BRK
nh:     RTS
stepw:  LDX #2
sw1:    LDA $20,X
        CMP #8
        BCS sw2
        SEC
        SBC #1
        BCS sw3
        LDA #$FF
sw3:    STA $20,X
sw2:    DEX
        BPL sw1
        INC $E202
        BNE sc1
        INC $E203
sc1:    LDA $E202
        STA $E024
        LDA $E203
        STA $E023
        DEC $15
        BNE nosp
        JSR rnd
        AND #3
        CMP #3
        BNE sp1
        LDA #1
sp1:    TAX
        LDA $20,X
        CMP #8
        BCC sp2
        LDA #7
        STA $20,X
sp2:    JSR rnd
        AND #3
        CLC
        ADC #2
        STA $15
nosp:   LDA $E202
        AND #31
        BNE sp3
        LDA $14
        CMP #4
        BCC sp3
        DEC $14
sp3:    JSR draw
        JSR hit
        RTS
rnd:    LDA $16
        LSR A
        BCC r1
        EOR #$B4
r1:     STA $16
        RTS
draw:   LDA #0
        LDX #0
clr1:   STA $E080,X
        INX
        BNE clr1
        LDX #63
clr2:   STA $E180,X
        DEX
        BPL clr2
        LDA #$AA
        LDX #7
sep:    STA $E0F0,X
        STA $E158,X
        DEX
        BPL sep
        LDA #0
        STA $FA
        LDA $10
        LDX #1
        JSR blk
        LDA #6
        STA $FA
        LDA #0
        STA $F6
dh:     LDX $F6
        LDA $20,X
        CMP #8
        BCS dn
        TAX
        LDA $F6
        JSR blk
dn:     INC $F6
        LDA $F6
        CMP #3
        BNE dh
        RTS
blk:    TAY
        TXA
        CLC
        ADC lanelo,Y
        STA $FB
        LDA lanehi,Y
        STA $FC
        LDY #0
        LDX $FA
        LDA #6
        STA $F7
bk1:    LDA pats,X
        STA ($FB),Y
        TYA
        CLC
        ADC #8
        TAY
        INX
        DEC $F7
        BNE bk1
        RTS
lanelo: .byte $90, $F8, $60
lanehi: .byte $E0, $E0, $E1
pats:   .byte $18, $7E, $FF, $FF, $66, $66
        .byte $00, $18, $3C, $7E, $FF, $00
