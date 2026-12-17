# TI-8X-Graphics-Exporter
A script to convert Aseprite images to TI-8X calculator bitmaps

## How to use

First, make sure that your Aseprite drawing is set to indexed color mode, and that you've placed the lua file in the scripts folder. The script will only look at the 0th and 1st index colors. No greyscale support, sorry. 


![](img/ti-8x0.png)


Run the script.


![](img/ti-8x1.png)


### Full Screen Mode

There are two options you can choose from. Full Screen is a simple left to right, top to bottom bitmap designed to be used with a full screen's worth of data.

If you want to though, you could use this for smaller sprites, but I would recommend Column Sprite mode for that. But first...

Choose the destination, and for this example, we will also choose Full Screen Mode.


![](img/ti-8x2.png)


The data is saved as a raw .inc file.


![](img/ti-8x3.png)


Include it in your assembly file.


![](img/ti-8x4.png)


Then you just need to copy the data to the screen and BAM!


![](img/ti-8x5.png)


### Column Sprite Mode

Column Sprite mode is designed to write an 8xN size Column Sprite using a custom assembly that I wrote. I really only intended to use this script for one game, and that game only has 8x4 and 8x8 size sprites, so I just wrote up custom assembly for those two sizes. I've included that assembly, which you can feel free to use and modify for your own needs. 


![](img/col0.png)


Once you've chosen your height, N, you can then you can choose to overwrite the Label data. Label data is saved as a sprite.properties array in Aseprite. This means that you only need to fill out the properties once, and then the next time you export, all of your labels will remain in tact. This is what it looks like when you select to overwrite. 


![](img/col1.png)


For each 8xN sprite, you will be prompted to write a label. The label will be useful if you want to export an entire spritesheet, as I am doing in this example for my Arrowhead's four different directions. You can also skip labels in case you are building something made up of multiple sprites or something. It'll simply just skip the label writing. 


![](img/col2.png)


Again, all of your labels will be there in your .inc file. Make sure that you don't forget to add the colon (:) at the end, otherwise SPASM or whatever assembler you are using won't be happy. 


![](img/col3.png)


Again, I've included some simple assembly routines for drawing. Perhaps they're not the most versatile, but the game I'm making (made?) only has a couple different types of sprites, so hardcoding makes for faster code than an all-purpose algorithm. 