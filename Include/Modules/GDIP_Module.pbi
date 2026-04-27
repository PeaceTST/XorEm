; **********************************************************
; Module::GDIP
; Gdiplus API-Support: BMP,GIF,JPG,EXIF,PNG,TIFF,ICO,WMF,EMF
; 07-03-2026 / PB v6.30
; Peace^Testaware
; **********************************************************

DeclareModule	GDIP

	#ID$			=	"26.3.7"
	#ID_NAME$	=	"GDIP Module v"	+	#ID$

	CompilerIf	Defined(PB_Compiler_64Bit,#PB_Constant)	=	0
		#PB_Compiler_64Bit	=	0
	CompilerEndIf
	CompilerIf	Defined(PB_Compiler_32Bit,#PB_Constant)	=	0
		#PB_Compiler_32Bit	=	1
	CompilerEndIf
	CompilerIf	Defined(PB_Image_TransparentBlack,#PB_Constant)	=	0
		#PB_Image_TransparentBlack	=	0
	CompilerEndIf

	Structure	Union
		StructureUnion
			a.a
			b.b
			w.w
			l.l
			i.i
			q.q
		EndStructureUnion
	EndStructure
	Structure	StreamObject
		*block
		*bits
		stream.ISTREAM
	EndStructure
	CompilerIf Defined(GdiplusStartupInput, #PB_Structure) = #Null
		Structure	GdiplusStartupInput
			GdiPlusVersion.l
			*DebugEventCallback.DebugEventProc
			SuppressBackgroundThread.i
			SuppressExternalCodecs.i
		EndStructure
	CompilerEndIf

	Import	"gdiplus.lib"	; Purebasic/Libs/
		CompilerIf	#PB_Compiler_64Bit
			GdipCreateBitmapFromStream(stream , *img)					As	"GdipCreateBitmapFromStream"
			GdipCreateFromHDC(*hdc, *gfx)									As	"GdipCreateFromHDC"
			GdipDeleteGraphics(*gfx)										As	"GdipDeleteGraphics"
			GdipDisposeImage(*img)											As	"GdipDisposeImage"
			GdipDrawImageRectI(*gfx, *img, x, y, Width, Height)	As	"GdipDrawImageRectI"
			GdipGetImageHeight(*img, *Height)							As	"GdipGetImageHeight"
			GdipGetImageWidth(*img, *Width)								As	"GdipGetImageWidth"
			GdiplusShutdown(*token)											As	"GdiplusShutdown"
			GdiplusStartup(*token, *input, Mode)						As	"GdiplusStartup"
			CompilerIf	0
				GdipGetImageEncodersSize(*number, *size)					As	"GdipGetImageEncodersSize"
				GdipGetImageEncoders(number, Size, *pImageCodecInfo)	As	"GdipGetImageEncoders"
				GdipSaveImageToFile(*Image, *File, *encoderCLSID, n)	As	"GdipSaveImageToFile"
				GdipImageGetFrameDimensionsCount(*Image, *dimensionsCount)	As	"GdipImageGetFrameDimensionsCount"
				GdipImageGetFrameCount(*Image, *FrameDimensionPage, *count)	As	"GdipImageGetFrameCount"
			CompilerEndIf
		CompilerElse
			GdipCreateBitmapFromStream(stream , *img)					As	"_GdipCreateBitmapFromStream@8"
			GdipCreateFromHDC(*hdc, *gfx)									As	"_GdipCreateFromHDC@8"
			GdipDeleteGraphics(*gfx)										As	"_GdipDeleteGraphics@4"
			GdipDisposeImage(*img)											As	"_GdipDisposeImage@4"
			GdipDrawImageRectI(*gfx, *img, x, y, Width, Height)	As	"_GdipDrawImageRectI@24"
			GdipGetImageHeight(*img, *Height)							As	"_GdipGetImageHeight@8"
			GdipGetImageWidth(*img, *Width)								As	"_GdipGetImageWidth@8"
			GdiplusShutdown(*token)											As	"_GdiplusShutdown@4"
			GdiplusStartup(*token, *input, Mode)						As	"_GdiplusStartup@12"
			CompilerIf	0
				GdipGetImageEncodersSize(*number, *size)					As	"_GdipGetImageEncodersSize@8"
				GdipGetImageEncoders(number, Size, *pImageCodecInfo)	As	"_GdipGetImageEncoders@12"
				GdipSaveImageToFile(*Image, *File, *encoderCLSID, n)	As	"_GdipSaveImageToFile@16"
				GdipImageGetFrameDimensionsCount(*Image, *dimensionsCount)	As	"_GdipImageGetFrameDimensionsCount@8"
				GdipImageGetFrameCount(*Image, *FrameDimensionPage, *count)	As	"_GdipImageGetFrameCount@12"
			CompilerEndIf
		CompilerEndIf
	EndImport

	Declare	Catch(Image, *Memory.Union, Length.q, Flags=0)

EndDeclareModule

Module	GDIP
	Procedure	Catch(Image, *Memory.Union, Length.q, Flags=0)

		Protected	*token, *img, *gfx, *hDC, ID, w, h
		Protected	input.GdiplusStartupInput, Stream.StreamObject

		If	Length	>	*Memory	:	Length	-	*Memory	:	EndIf

		If	Flags	; <> 0?
			Flags	=	#PB_Image_TransparentBlack
		Else
			Flags	=	#PB_Image_Transparent	; default
		EndIf

		With	RS_GDIP

			input\GdiPlusVersion	=	1

			GdiplusStartup(@*token, @input, #Null)

			If *token

				Stream\block	=	GlobalAlloc_(#GHND, Length)
				Stream\bits		=	GlobalLock_(Stream\block)

				MoveMemory(*Memory, Stream\bits, Length)
				;MoveMemory_(Stream\bits, *Memory, Length)

				If CreateStreamOnHGlobal_(Stream\bits, 0, @Stream\stream)	=	#S_OK

					GdipCreateBitmapFromStream(Stream\stream , @*img)

					If *img

						GdipGetImageWidth(*img,  @w)
						GdipGetImageHeight(*img, @h)

						ID	=	CreateImage(Image, w, h, 32, Flags)	;#PB_Image_Transparent)

						If	ID

							If	Image	<>	#PB_Any	:	ID	=	Image	:	EndIf

							*hDC	=	StartDrawing(ImageOutput(ID))
							GdipCreateFromHDC(*hDC, @*gfx)
							GdipDrawImageRectI(*gfx, *img, 0, 0, OutputWidth(), OutputHeight())
							StopDrawing()

						EndIf

						GdipDeleteGraphics(*gfx)
						GdipDisposeImage(*img)

					EndIf

				EndIf

				Stream\stream\Release()
				GlobalUnlock_(Stream\bits)
				GlobalFree_(Stream\block)

				GdiplusShutdown(*token)

				ProcedureReturn	ID

			EndIf

		EndWith

	EndProcedure
EndModule
; IDE Options = PureBasic 6.30 (Windows - x86)
; Folding = BgA+
; CompileSourceDirectory