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

CompilerIf	0	; SavePNG (Fail)
					;- CodecInfo\MimeType
	#Jpg_Encoder	=	"image/jpeg"
	#Gif_Encoder	=	"image/gif"
	#Bmp_Encoder	=	"image/bmp"
	#Png_Encoder	=	"image/png"
	#Tif_Encoder	=	"image/tiff"
	CompilerIf Defined(ImageCodecInfo, #PB_Structure) = #Null
		Structure	ImageCodecInfo
			clsid.CLSID
			formatID.GUID
			*codecName
			*dllName
			*formatDescription
			*filenameExtension
			*mimeType
			flags.l
			version.l
			sigCount.l
			sigSize.l
			*sigPattern.byte
			*sigMask.byte
		EndStructure
	CompilerEndIf
	Procedure StringToBStr(string$) ; By Zapman Inspired by Fr34k
		Protected Unicode$ = Space(Len(String$)* 2 + 2)
		Protected bstr_string.i
		PokeS(@Unicode$, String$, -1, #PB_Unicode)
		bstr_string = SysAllocString_(@Unicode$)
		ProcedureReturn bstr_string
	EndProcedure
	Procedure	GetEncoderClsid(format$, *Clsid.CLSID)

		Protected number
		Protected Size
		Protected *pImageCodecInfo.ImageCodecInfo
		Protected i, *memory

		GdipGetImageEncodersSize(@number, @Size)
		If Size = 0	:	ProcedureReturn	:	EndIf

		*memory = AllocateMemory(Size)
		If *memory = #Null	:	ProcedureReturn	:	EndIf

		*pImageCodecInfo = *memory
		GdipGetImageEncoders(number, Size, *pImageCodecInfo)

		For i = 1 To number
			If format$ = PeekS(*pImageCodecInfo\MimeType, -1, #PB_Unicode)
				CopyMemory(*pImageCodecInfo\clsid, *Clsid, SizeOf(CLSID))
				FreeMemory(*memory)
				ProcedureReturn i
			EndIf
			*pImageCodecInfo + SizeOf(ImageCodecInfo)
		Next

		FreeMemory(*memory)

	EndProcedure
	Procedure	GDI_SaveImage(ID, File$)

		Static	encoderCLSID.GUID
		Protected	emf_hDC, img_hDC, oldImage, hEMF, tmpEMF$, hDC, hDcComp, uSize, *pBuffer, hWmf, hWmfNew

		Protected	*Image	=	ImageOutput(ID), RetVal

		;	*Image	=	StartDrawing(ImageOutput(ID))

		Select	UCase(GetExtensionPart(File$))	; Bildformat anhand Endung erstellen/speichern

			Case	"BMP"
				If	GetEncoderClsid(#Bmp_Encoder, @encoderCLSID)
					RetVal	=	GdipSaveImageToFile(*Image, StringToBStr(File$), @encoderCLSID, 0)
				EndIf

			Case	"JPG","JPEG"
				If	GetEncoderClsid(#Jpg_Encoder, @encoderCLSID)
					RetVal	=	GdipSaveImageToFile(*Image, StringToBStr(File$), @encoderCLSID, 0)
				EndIf

			Case	"PNG"
				If	GetEncoderClsid(#Png_Encoder, @encoderCLSID)
					RetVal	=	GdipSaveImageToFile(*Image, StringToBStr(File$), @encoderCLSID, 0)
				EndIf

			Case	"TIF","TIFF"
				If	GetEncoderClsid(#Tif_Encoder, @encoderCLSID)
					RetVal	=	GdipSaveImageToFile(*Image, StringToBStr(File$), @encoderCLSID, 0)
				EndIf

			Case	"GIF"
				If	GetEncoderClsid(#Gif_Encoder, @encoderCLSID)
					RetVal	=	GdipSaveImageToFile(*Image, StringToBStr(File$), @encoderCLSID, 0)
				EndIf

				; 		Case	"EMF"
				; 			emf_hDC = CreateEnhMetaFile_(0, @File$, 0, 0)
				; 			If emf_hDC
				; 				img_hDC = CreateCompatibleDC_(emf_hDC)
				; 				oldImage = SelectObject_(img_hDC, ImageID(#IMG_GDI))
				; 				BitBlt_(emf_hDC, 0, 0, Width,Height, img_hDC, 0, 0, #SRCCOPY)
				; 				SelectObject_(img_hDC, oldImage)
				; 				DeleteDC_(img_hDC)
				; 				hEMF = CloseEnhMetaFile_(emf_hDC)
				; 				DeleteEnhMetaFile_(hEMF)
				; 			EndIf
				;
				; 		Case	"WMF"
				; 			tmpEMF$ =  GetHomeDirectory()+"tmp_EMF.emf"
				; 			emf_hDC = CreateEnhMetaFile_(0, @tmpEMF$, 0, 0)
				; 			If emf_hDC
				; 				img_hDC = CreateCompatibleDC_(emf_hDC)
				; 				oldImage = SelectObject_(img_hDC, ImageID(#IMG_GDI))
				; 				BitBlt_(emf_hDC, 0, 0, Width,Height, img_hDC, 0, 0, #SRCCOPY)
				; 				SelectObject_(img_hDC, oldImage)
				; 				DeleteDC_(img_hDC)
				; 				hEMF = CloseEnhMetaFile_(emf_hDC)
				; 				DeleteEnhMetaFile_(hEMF)
				; 				;**********************
				; 				hDC = GetDC_(GetDesktopWindow_());
				; 				hDcComp = CreateCompatibleDC_(hDc);
				; 				ReleaseDC_(GetDesktopWindow_(), hDc);
				; 				SetMapMode_(hDcComp,#MM_ANISOTROPIC);
				; 				hEmf = GetEnhMetaFile_(@tmpEMF$)
				; 				uSize = GetWinMetaFileBits_(hEmf, 0, #Null, #MM_ANISOTROPIC, hDcComp);
				; 				*pBuffer = GlobalAlloc_(#GPTR, uSize)											;
				; 				GetWinMetaFileBits_(hEmf, uSize, *pBuffer, #MM_ANISOTROPIC, hDcComp)	;
				; 				hWmf = SetMetaFileBitsEx_(uSize, *pBuffer)
				; 				PlayMetaFile_(hDcComp, hWmf);
				; 				hWmfNew = CopyMetaFile_(hWmf, File$)
				; 				DeleteMetaFile_(hWmfNew);
				; 				DeleteMetaFile_(hWmf)	;
				; 				DeleteEnhMetaFile_(hEmf);
				; 				GlobalFree_(*pBuffer)	;
				; 				DeleteDC_(hDcComp)		;
				; 				DeleteFile(tmpEMF$)
				; 			EndIf

		EndSelect

		;StopDrawing()

		ProcedureReturn	RetVal

	EndProcedure
	DataSection
		; 	IconHeader_32:
		; 	Data.l 0,0,1,0,0,0,0,16,0,0,0,0
		; 	Header:
		; 	Data.l 0,0,2,0,0,0,0,16,0,0,0,0
		FrameDimensionPage:
		Data.l  $7462DC86
		Data.u  $6180, $4C7E
		Data.b  $8E, $3F, $EE, $73, $33, $A7, $A4, $83
	EndDataSection
CompilerEndIf
; IDE Options = PureBasic 6.30 (Windows - x86)
; Folding = BgA+
; CompileSourceDirectory