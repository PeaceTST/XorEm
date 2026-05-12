; *************************************
; Module::Font (MemoryFont)
; 11-05-2026 / PB v6.30
; Peace^Testaware
; *************************************

DeclareModule	Font
	
	#ID$			=	"26.5.11"
	#ID_NAME$	=	"Font Module v"	+	#ID$

	Structure	RS_MemFont
		ID.i		; ID
		*hFont	; hFontID
		*rFont	; hRessource
	EndStructure

	Global	NewMap	RS_MemFont.RS_MemFont()

	Declare	ID()
	Declare	Is(ID)
	Declare	Free(ID)
	Declare	Init(ID, Font$, *Memory, Length.q, h=0, w=0, Flags=0)
	Declare	Set(ID)
	Declare	System(ID, h)

EndDeclareModule

Module	Font

	;- *** MapMemoryFont ***

	Procedure	ID()
		ProcedureReturn	RS_MemFont()\hFont
	EndProcedure
	Procedure	Is(ID)

		; return ptr & set element(id) or #null

		If	FindMapElement(RS_MemFont(), Str(ID))
			ProcedureReturn	RS_MemFont()\hFont
		EndIf

	EndProcedure
	Procedure	Free(ID)

		With	RS_MemFont()

			If	ID	<=	#PB_All

				ForEach	RS_MemFont()
					If	\hFont	:	DeleteObject_(\hFont)				:	EndIf
					If	\rFont	:	RemoveFontMemResourceEx_(\rFont)	:	EndIf
				Next

				ClearMap(RS_MemFont())

			Else

				If	Is(ID)

					If	\hFont	:	DeleteObject_(\hFont)				:	EndIf
					If	\rFont	:	RemoveFontMemResourceEx_(\rFont)	:	EndIf

					DeleteMapElement(RS_MemFont())

				EndIf

			EndIf

		EndWith

	EndProcedure
	Procedure	Init(ID, Font$, *Memory, Length.q, h=0, w=0, Flags=0)

		; Return hFont -> FontID()

		Protected	lf.LOGFONT

		If	Length	>	*Memory	:	Length	-	*Memory	:	EndIf

		Free(ID)	:	AddMapElement(RS_MemFont(), Str(ID))

		RS_MemFont()\ID		=	ID
		RS_MemFont()\rFont	=	AddFontMemResourceEx_(*Memory, Length, 0, @"1")

		If	RS_MemFont()\rFont

			With	lf

				\lfHeight			=	h
				\lfWidth				=	w
				;\lfEscapement		=	0
				;\lfOrientation	=	0
				\lfWeight			=	Bool(Flags & #PB_Font_Bold)	*	700	; * 300 + 400
				\lfItalic			=	Bool(Flags & #PB_Font_Italic)
				\lfUnderline		=	Bool(Flags & #PB_Font_Underline)
				\lfStrikeOut		=	Bool(Flags & #PB_Font_StrikeOut)
				\lfCharSet			=	#DEFAULT_CHARSET
				\lfOutPrecision	=	#OUT_DEFAULT_PRECIS
				\lfClipPrecision	=	#CLIP_DEFAULT_PRECIS
				\lfPitchAndFamily	=	#DEFAULT_PITCH | #FF_DONTCARE

				If	Flags & #PB_Font_HighQuality
					\lfQuality		=	#CLEARTYPE_QUALITY
				Else
					\lfQuality		=	#NONANTIALIASED_QUALITY	; default
				EndIf

				PokeS(@\lfFaceName[0], Font$)	; remember: NOT "fontfile.ttf" only real TITLE of font!

			EndWith

			RS_MemFont()\hFont	=	CreateFontIndirect_(@lf)

			If	RS_MemFont()\hFont	; all OK!
				ProcedureReturn	RS_MemFont()\hFont
			EndIf

		EndIf

		; Error!
		Free(ID)

	EndProcedure
	Procedure	Set(ID)

		If	Is(ID)
			ProcedureReturn	RS_MemFont()\hFont
		EndIf

		ProcedureReturn	GetGadgetFont(#PB_Default)

	EndProcedure
	Procedure	System(ID, h)
		
		; Init the standard systemfont
		
		If	IsFont(ID)	:	ProcedureReturn	FontID(ID)	:	EndIf

		Protected	pvParam.NONCLIENTMETRICS

		pvParam\cbSize	=	SizeOf(NONCLIENTMETRICS)

		SystemParametersInfo_(#SPI_GETNONCLIENTMETRICS, 0, @pvParam, 0)

		If	LoadFont(ID, PeekS(@pvParam\lfCaptionFont\lfFaceName[0]), h)
			ProcedureReturn	FontID(ID)
		EndIf

	EndProcedure

EndModule
; IDE Options = PureBasic 6.30 (Windows - x86)
; Folding = F5
; SharedUCRT
; CompileSourceDirectory