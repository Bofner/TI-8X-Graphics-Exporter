;=========================================================
; Sprite Handler
;=========================================================
MIN_SPRITE_Y                .EQU    $00
MAX_SPRITE_Y                .EQU    $40
MIN_SPRITE_X                .EQU    $00
MAX_SPRITE_X                .EQU    $60
SPRITE_WIDTH                .EQU    $08
CALC_SPRITE_X_DIFFERENCE    .EQU    $07

; Buffer to copy from when writing 8x4 pixel sprites
columnSpriteLeftBuffer:     .DB     $00
                            .DB     $00
                            .DB     $00
                            .DB     $00
columnSpriteRightBuffer:    .DB     $00
                            .DB     $00
                            .DB     $00
                            .DB     $00
; Points to the Bitmap data for the current sprite
spriteBitmapPointer:        .DW     $0000
; Holds sprite.xPos
spriteXPos:                 .DB     $00
spritexPosOffset:           .DB     $00
; Holds sprite.yPos
spriteYPos:                 .DB     $00


;=========================================================
; Calculates address based on a sprite's X and Y Coords
;=========================================================
; Parameters:   HL -> sprite.xPosHi
;               (SpriteDataPointer) -> sprite.Bitmap
; Output:       TBD
; Affects:      TBD
ConvertCoordsToAddress:
; Convert X,Y Coords to PlotSScreen Address Offset
    ld a, (hl)              ; X Coord
    ld (spriteXPos), a      ; Hold on X
    srl a                   ; / 2
    srl a                   ; / 4
    srl a                   ; XCoord / 8 because X Coords are in bytes
    ld c, a                 ; C = Offset (X Portion)
    inc hl                  ; yPosLo
    inc hl                  ; yPosHi
    ld a, (hl)              ; Y Coord
    ld (spriteYPos), a      ; Hold on Y
    ; Multiply by 12 bc each row is 12 bytes
    ld hl, $0000
    ld de, ROW_DISTANCE     ; 12 x Y Coord
    cp MIN_SPRITE_Y
    jr z, PlotSScreenOffsetLoopFinish
    ld b, a                 ; B = Y Coord
; DE x B
PlotSScreenOffsetLoop:
    add hl, de
    djnz PlotSScreenOffsetLoop
    ; HL = Offset (Y Portion)
PlotSScreenOffsetLoopFinish:
; Update the Address Offset
    ld b, $00
    add hl, bc                          ; HL = Offset (X + Y Portion)
    push hl
    pop bc                              ; BC = Offset
; Set coordinate to draw
    ld hl, PlotSScreen            
    add hl, bc                          ; HL -> PlotSScreen + Offset
    ld bc, (spriteBitmapPointer)        ; BC -> Tile Data
    ; DE = ROW_DISTANCE

; Determine if this sprite needs to be split into 2 columns
; If X % 8 == 0 then continue, otherwise, 2 sprite Column Sprite logic
    ld a, (spriteXPos)
    and CALC_SPRITE_X_DIFFERENCE        ; A < 8
    jr nz, TwoColumnSprite              
    ; If 0, then we can write a single Column Sprite

;=========================================================
; Draw one 8x4 pixel Sprite Column
;=========================================================
; Parameters:   HL -> PloSScreen + Offset,
;               BC -> Tile Data,
;               DE = ROW_DISTANCE
; Output:       Updates keyState
; Affects:      A, BC, HL  
DrawSpriteColumn:
; Draw First row
    ld a, (bc)
    or (hl)
    ld (hl), a
    add hl, de  
    inc bc
; Draw Second row
    ld a, (bc)
    or (hl)
    ld (hl), a
    add hl, de  
    inc bc
; Draw Third row
    ld a, (bc)
    or (hl)
    ld (hl), a
    add hl, de  
    inc bc
; Draw Fourth row
    ld a, (bc)
    or (hl)
    ld (hl), a
    add hl, de  
    inc bc 

    ret


;=========================================================
; Splits an 8x4 Sprite into 2 columns
;=========================================================
; Parameters:   HL -> PloSScreen + Offset,
;               BC -> Tile Data,
;               DE = ROW_DISTANCE
;               A  = (spriteXPos) 
; Output:       Updates keyState
; Affects:      A, BC, HL  
TwoColumnSprite:
; Create the Buffers for ROW 0
    push hl
    push bc                             ; Save 
        and CALC_SPRITE_X_DIFFERENCE    ; Removes components that are bigger than 8
        ld (spritexPosOffset), a        ; (spritexPosOffset) = # of shifts we need
        ld a, (bc)                      ; A = Tile Data (1 of 4)
        ld hl, spritexPosOffset
        ld b, (hl)                      ; B = # of shifts we need
        ld hl, columnSpriteRightBuffer
        ld (hl), $00                    ; Reset Right Buffer
; 16-bit rotation: Rotates the 8-bit wide tile across into 2 8-bit tiles
ColumnSpriteXRow0Adjustment:
        srl a                           ; A = One step closer to Left Buffer Value
        rr (hl)                         ; Move Source pixel into the Right Buffer
        djnz ColumnSpriteXRow0Adjustment
        ; A = Left Buffer, Right Buffer Updated
        ld (columnSpriteLeftBuffer), a
    pop bc                              ; BC -> Tile Data
    inc bc                              ; BC -> Tile Data + 1

; Create the Buffers for ROW 1
    push bc                             ; Save 
        ld a, (bc)                      ; A = Tile Data (2 of 4)
        ld hl, spritexPosOffset
        ld b, (hl)                      ; B = # of shifts we need
        ld hl, columnSpriteRightBuffer + 1
        ld (hl), $00                    ; Reset Right Buffer
; 16-bit rotation: Rotates the 8-bit wide tile across into 2 8-bit tiles
ColumnSpriteXRow1Adjustment:
        srl a                           ; A = One step closer to Left Buffer Value
        rr (hl)                         ; Move Source pixel into the Right Buffer
        djnz ColumnSpriteXRow1Adjustment
        ; A = Left Buffer, Right Buffer Updated
        ld (columnSpriteLeftBuffer + 1), a
    pop bc                              ; BC -> Tile Data + 1
    inc bc                              ; BC -> Tile Data + 2

; Create the Buffers for ROW 2
    push bc                             ; Save 
        ld a, (bc)                      ; A = Tile Data (3 of 4)
        ld hl, spritexPosOffset
        ld b, (hl)                      ; B = # of shifts we need
        ld hl, columnSpriteRightBuffer + 2
        ld (hl), $00                    ; Reset Right Buffer
; 16-bit rotation: Rotates the 8-bit wide tile across into 2 8-bit tiles
ColumnSpriteXRow2Adjustment:
        srl a                           ; A = One step closer to Left Buffer Value
        rr (hl)                         ; Move Source pixel into the Right Buffer
        djnz ColumnSpriteXRow2Adjustment
        ; A = Left Buffer, Right Buffer Updated
        ld (columnSpriteLeftBuffer + 2), a
    pop bc                              ; BC -> Tile Data + 2
    inc bc                              ; BC -> Tile Data + 3

; Create the Buffers for ROW 3
        ld a, (bc)                      ; A = Tile Data (4 of 4)
        ld hl, spritexPosOffset
        ld b, (hl)                      ; B = # of shifts we need
        ld hl, columnSpriteRightBuffer + 3
        ld (hl), $00                    ; Reset Right Buffer
; 16-bit rotation: Rotates the 8-bit wide tile across into 2 8-bit tiles
ColumnSpriteXRow3Adjustment:
        srl a                           ; A = One step closer to Left Buffer Value
        rr (hl)                         ; Move Source pixel into the Right Buffer
        djnz ColumnSpriteXRow3Adjustment
        ; A = Left Buffer, Right Buffer Updated
        ld (columnSpriteLeftBuffer + 3), a

DrawTwoColumnSprite:
    pop hl                              ; HL -> PlotSScreen + Offset
    push hl                             ; Save PlotSScreen + Offset
    ld bc, columnSpriteLeftBuffer
    ; DE = ROW_DISTANCE
    call DrawSpriteColumn

    pop hl
    inc hl                              ; HL -> PlotSScreen + Offset + 1 (Because of X Coords)
    ld bc, columnSpriteRightBuffer
    call DrawSpriteColumn


    ret