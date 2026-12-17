TILE_HEIGHT             .EQU            $08
ROW_DISTANCE            .EQU            $0C

;=========================================================
; Draw Tile Graphics
;=========================================================
; Parameters:   ; IX -> Tile Data
                ; HL -> PloSScreen + Offset (Left Column)
                ; DE = ROW_DISTANCE
; Output:       ; None
; Affects:      ; A, B, DE, HL, IX
DrawTileGraphics:
    push hl                 ; Save PloSScreen + Offset (Left Column)
    ld b, TILE_HEIGHT       ; We are going one column at a time
    ld de, ROW_DISTANCE     ; Each row is 12 bytes lower
; Draw Tile row
DrawTileLeftColumn:
        ld a, (ix)
        ld (hl), a
        add hl, de  
        inc ix
        djnz DrawTileLeftColumn
    pop hl                  ; Recover PloSScreen + Offset (Left Column)
    ld b, TILE_HEIGHT
    inc hl                  ; HL -> PloSScreen + Offset (Right Column) 
DrawTileRightColumn:
    ld a, (ix)
    ld (hl), a
    add hl, de  
    inc ix
    djnz DrawTileRightColumn

DrawTileGraphicsEnd:

    ret