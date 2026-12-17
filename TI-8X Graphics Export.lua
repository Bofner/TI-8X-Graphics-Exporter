local sprite = app.activeSprite
-- Globals to be considered as constants
local TILE = 1
local MAP = 0
local spriteFullPath
local spriteFileName

--Slices to be turned into SGB Attributes
local slices = sprite.slices

--Grab the title of our aseprite file
if sprite then
    spriteFullPath = sprite.filename
    spriteFilePath = spriteFullPath:match("(.+)%..+$")
    spriteFileName = spriteFullPath:match("([^/\\]+)$"):match("(.+)%..+$")
end

-- Get a copy of the current sprite as a single layer
local frame = app.activeFrame
local img = Image(sprite.width, sprite.height, sprite.colorMode)
img:drawSprite(sprite, frame)


-- Function for getting our tile data etc
local function recordFullScreenBitmap(bitmapTable, img, sprite)
    -- Set up variables
    local currentX = 0
    local currentY = 0
    local currentByte = 1
    local pixelOff = 0
    local pixelOn = 1
    local pixelsWritten = 0
    local palette = sprite.palettes[1]
    -- A byte for writing the tile pattern one bit at a time
    local pixelOnBit = 0x80
    local tilePatternByte = 0x00

    -- Go across 8 pixels in a single tile
    for pixel = 0, sprite.width*sprite.height - 1, 1 do
        -- Grab the pixel color
        pixelStatus = img:getPixel(currentX, currentY)
        
        -- Write either a ZERO or a ONE to the current TilePatternByte
        if pixelStatus == palette:getColor(1).index then
            tilePatternByte = tilePatternByte | pixelOnBit
        end
        -- Right shift, since we are working through our tile LEFT to RIGHT
        pixelOnBit = pixelOnBit >> 1

        -- Update our Coordinates
        if currentX >= sprite.width - 1 then
            -- Save bitmap
            currentX = 0
            currentY = currentY + 1
            -- Save our Tile Pattern Byte to the buffer
            bitmapTable[currentByte] = tilePatternByte
            -- Reset pattern savers
            pixelOnBit = 0x80
            tilePatternByte = 0x00
            currentByte = currentByte + 1
        elseif pixelOnBit == 0 then
            -- Save our Tile Pattern Byte to the buffer
            bitmapTable[currentByte] = tilePatternByte
            -- Reset pattern savers
            pixelOnBit = 0x80
            tilePatternByte = 0x00
            currentByte = currentByte + 1
            currentX = currentX + 1
        else
            currentX = currentX + 1
        end
    end
end


-- Function for getting our tile data etc in 8xN Columns for sprite export
local function recordColumnSpriteBitmap(bitmapTable, img, sprite, columnSpriteN)
    -- Set up variables
    local columnSpriteWidth = 8
    local columnsSpriteCount = (sprite.width / 8) * (sprite.height / columnSpriteN)
    local numColumns = sprite.width / 8
    local currentX = 0
    local saveX = currentX
    local currentY = 0
    local saveY = currentY
    local deltaY = 0
    local currentByte = 1
    local pixelOff = 0
    local pixelOn = 1
    local pixelsWritten = 0
    local palette = sprite.palettes[1]
    -- A byte for writing the tile pattern one bit at a time
    local pixelOnBit = 0x80
    local tilePatternByte = 0x00

    -- Perform our check to see if the N supplied by the user actually fits the dimensions 
    -- CHECK HERE

    -- Go through each of the Column Sprite's N rows
    for columnSprite = 1, columnsSpriteCount, 1 do
        saveX = currentX
        saveY = currentY

        for rowBytes = 0, columnSpriteN - 1, 1 do 
            currentX = saveX
            -- Check through all 8 pixels per N rows
            for pixel = 0, 8 - 1, 1 do
                -- Grab the pixel color
                pixelStatus = img:getPixel(currentX, currentY)
                
                -- Write either a ZERO or a ONE to the current TilePatternByte
                if pixelStatus == palette:getColor(1).index then
                    tilePatternByte = tilePatternByte | pixelOnBit
                end
                -- Right shift, since we are working through our tile LEFT to RIGHT
                pixelOnBit = pixelOnBit >> 1

            -- Update our Coordinates
                currentX = currentX + 1
            end    
            -- We have gone through a single row for one Column Sprite
            currentY = currentY + 1
            -- Save our Tile Pattern Byte to the buffer
            bitmapTable[currentByte] = tilePatternByte
            -- Reset pattern savers
            pixelOnBit = 0x80
            tilePatternByte = 0x00
            currentByte = currentByte + 1
        end
        -- We have made it through a single Column Sprite

        if currentX >= sprite.width then
            currentX = 0
            -- currentY stays the same
        else
            -- currentX gets dealt with at the top of the loop
            currentY = saveY
        end
    end    
end


-- Function to write the Color Map Data to inc files for use in SG-100/MSX projects
-- Function to write the Color Map Data to inc files for use in SG-100/MSX projects
local function writeBitmapToIncFile(file, bitmapData, sprite)

    local bitmapFile = io.open(file, "w")
    -- Header comment message
    bitmapFile:write("; Bitmap file for use with TI-8X Z80 Assembly programs\n; Export Script by Steelfinger Studios\n \n")
    -- Copy map data to Inc File
    local rowByte = 1
    -- Beginning of the first row of tiles
    bitmapFile:write(".DB ")
    for byte = 1, #bitmapData, 1 do
        bitmapFile:write("$" .. string.format("%02X", bitmapData[byte]))
        rowByte = rowByte + 1
        -- The screen is 12 bytes wide
        if rowByte > sprite.width / 8 and byte ~= #bitmapData then
            bitmapFile:write(" \n")
            bitmapFile:write(".DB ")
            rowByte = 1
        elseif byte ~= #bitmapData then
            bitmapFile:write(", ")
        end
    end
    bitmapFile:close();

end


-- Function to write the Color Map Data to inc files for use in SG-100/MSX projects
local function writeColumnSpriteBitmapToIncFile(file, bitmapData, sprite, slices, columnSpriteN)

    local bitmapFile = io.open(file, "w")
    local labelIndex = 1
    local numColumnSprites = (sprite.width / 8) * (sprite.height / columnSpriteN)
    local columnSpriteSize = numColumnSprites * columnSpriteN
    -- Header comment message
    bitmapFile:write("; Column Sprite Bitmap file for use with TI-8X Z80 Assembly programs\n; Export Script by Steelfinger Studios\n \n")
    -- Write out the 0th Label: using the slices (if there are any)
    if sprite.properties[labelIndex] ~= nil then
        bitmapFile:write(sprite.properties[labelIndex])
        bitmapFile:write(" \n")
        labelIndex = labelIndex + 1
    end

    -- Beginning of the first row of tiles
    bitmapFile:write(".DB ")
    for byte = 1, #bitmapData, 1 do
        bitmapFile:write("$" .. string.format("%02X", bitmapData[byte]) .. "\n")
        -- Write out the 0th Label: using the slices (if there are any)
        if sprite.properties[labelIndex] ~= nil then
            if byte % columnSpriteN == 0 and byte ~= #bitmapData then
                bitmapFile:write(" \n")
                bitmapFile:write(sprite.properties[labelIndex])
                bitmapFile:write(" \n")
                labelIndex = labelIndex + 1
            end
        end

        if byte ~= #bitmapData then
            bitmapFile:write(".DB ")
        end
        

    end
    bitmapFile:close();

end


local function createColumnSpriteLabels(sprite, columnSpriteN)
    -- Highlight the area that contains a sprite by using the N determined by the user	
    local currentColumnSpriteX = 0
    local currentColumnSpriteY = 0
    local columnSpriteRect = Rectangle(currentColumnSpriteX, currentColumnSPriteY, 8, columnSpriteN)
    local currentColumnSprite = 1
    local numColumnSprites = (sprite.width / 8) * (sprite.height / columnSpriteN)
    sprite.properties = {}

    for currentColumnSprite = 1, numColumnSprites, 1 do
        columnSpriteRect = Rectangle(currentColumnSpriteX, currentColumnSpriteY, 8, columnSpriteN)
        -- DIALOGUE
        local dlg = Dialog {title = "Column Sprite Label  ", hexpand = true}
		dlg:label{
			id = "columnSpriteLabels",
			text = "Input label (ExampleLabel:) for the Column Sprite at " .. currentColumnSpriteX .. ", " .. currentColumnSpriteY .. "."
			}
        dlg:entry{ id="labelName",
            label="Label Name:",
            text="",
            focus=true,
            }
		dlg:button{
			id = "ok",
			text = "OK",
			focus = false,
			selected = false,
			onclick = function()
                local data = dlg.data
				sprite.properties[currentColumnSprite] = data.labelName
				dlg:close()
			end
			}

		dlg:newrow()
		dlg:button{
			id = "skip",
			text = "Skip Column Sprite",
			focus = false,
			selected = false
			}
		dlg:newrow()
		dlg:button{ id="cancel", text="Cancel" }

		sprite.selection:deselect()
		app.refresh()
		sprite.selection:select(columnSpriteRect)
		dlg:show()
		local data = dlg.data
	--Save the palette index for each attribute
		if data.cancel then
			sprite.selection:deselect()
			return
		end

	--Skip this one
		if data.skipSlice then
			sprite.properties[currentColumnSprite] = " "
		end

        sprite.selection:deselect()
        app.refresh()
        
        currentColumnSpriteX = currentColumnSpriteX + 8
        if currentColumnSpriteX >= sprite.width then
            currentColumnSpriteX = 0
            currentColumnSpriteY = currentColumnSpriteY + columnSpriteN
        end
        
    end
end


-- Export drawing as a background
local function exportBitmap(img, sprite, slices)
    --Menu that pops up in Aseprite
    local dlg = Dialog()
    local function toggleColumnSprite()
            local data = dlg.data
            if data.exportType == "8xN Column Sprite" then
                dlg:modify{ id="columnSpriteN", enabled = true }
                dlg:modify{ id="overwriteSpriteData", enabled = true }
            else
                dlg:modify{ id="columnSpriteN", enabled = false }
                dlg:modify{ id="overwriteSpriteData", enabled = false }
            end
        end
    dlg:label{ 	id    = "exporterTitle",
				label = "TI-8X Graphics Export"}
    dlg:file{ id="bitmapFile",
            label="Bitmap-File",
            title="TI-8X Export File",
            open=false,
            save=true,
            filename= spriteFilePath .. "Bitmap",
            filetypes={ "inc" }}
    dlg:combobox{ id="exportType",
		  	  label="Export Type",
		  	  option="Full Screen",
		  	  options={ "Full Screen","8xN Column Sprite"},
              onchange = toggleColumnSprite
			}
    dlg:number{ id="columnSpriteN", label="Sprite Height (N)", 
                text="8", 
                value=8, 
                min = 1, 
                max=64,
                enabled = false}
    dlg:check{ id="overwriteSpriteData",
            text="Overwrite Label Data",
            selected=false,
            enabled=false}
    dlg:button{ id="ok", text="OK", focus = true}
    dlg:button{ id="cancel", text="Cancel" }
    dlg:show()
    local data = dlg.data

    if data.ok then
        -- Make our labels
        if data.overwriteSpriteData == true then
            createColumnSpriteLabels(sprite, data.columnSpriteN)
        end
        -- Tile patterns for each 1/3 of the screen
        local bitmapTable = {}
        -- Record tile data
        if data.exportType == "Full Screen" then
            -- Record tiles
            recordFullScreenBitmap(bitmapTable, img, sprite)
            -- Write to file
            writeBitmapToIncFile(data.bitmapFile, bitmapTable, sprite)
        else
            -- Record Tiles
            recordColumnSpriteBitmap(bitmapTable, img, sprite, data.columnSpriteN)
            -- Write to file
            writeColumnSpriteBitmapToIncFile(data.bitmapFile, bitmapTable, sprite, slices, data.columnSpriteN)
        end
        
        
    end

end


-- Start user interaction

-- Check constrains
if sprite == nil then
  app.alert("No Sprite...")
  return
end
if sprite.colorMode ~= ColorMode.INDEXED then
  app.alert("Sprite needs to be indexed")
  return
end

exportBitmap(img, sprite, slices)