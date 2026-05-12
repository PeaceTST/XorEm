; *************************************
; XorEm v1.04
; 11-05-2026 / PB v6.30
; Peace^Testaware
; *************************************

EnableExplicit

#ID_VER$	=	"1.04"

UseSHA3Fingerprint()
UseCRC32Fingerprint()

CompilerIf	#PB_Compiler_32Bit
	#ID_XOS$	=	"x86"
CompilerElse
	#ID_XOS$	=	"x64"
CompilerEndIf

CompilerSelect	#PB_Compiler_Backend
	CompilerCase	#PB_Backend_Asm
		#ID_COMPILER$	=	"ASM"
	CompilerDefault	;	#PB_Backend_C
		#ID_COMPILER$	=	"C"
CompilerEndSelect

Macro	ID_MAGIC(a,b,c,d)
	((a)|(b<<8)|(c<<16)|(d<<24))
EndMacro

#ID_XOR	=	ID_MAGIC('X','O','R','!')
#ID_RTF	=	ID_MAGIC('{','\','r','t')

#ST_DEFAULT			=	$0
#ST_UNICODE			=	$8
#ST_PLAINTEXTONLY	=	$20

#FONT$	=	"Dina"

#BUFFER_SIZE	=	2 * 1024 * 1024 ; 2 MB
#BUFFER_CHAR	=	2 * 8

#W_ID	=	0
#W_W	=	640	; WindowWidth
#W_H	=	480	; WindowHeight

Enumeration	; Gadgets
	#Gadget_Start
	#G_Save
	#G_Abort
	#G_Copy
	#G_IsUNI
	#G_IsUT8
	#G_IsASC
	#G_IsRTF
	#G_IsHTM
	#G_IsHEX
	#G_IsPIC
	#G_Text
	#G_UniText
	#G_RtfText
	#G_HtmText
	#G_HexText
	#G_HexHead
	#G_PicArea
	#G_PicShow
	#G_CallFile
	#G_CallBytes
	#G_CallTotal
	#G_CallAbort
	#Gadget_End
EndEnumeration

Enumeration	1	; MemoryFont
	#MEMFONT_TEXT
EndEnumeration

EnumerationBinary	; Flags
	#Flag_EnCrypt
	#Flag_DeCrypt
EndEnumeration

Structure	RS_Entry
	File$
	Save$
	iSize.q
EndStructure
Structure	RS_XorEm
	iImage.i
	iTime.q
	iTotalSize.q	; Multi
	IsAbort.i
	List	RS_Entry.RS_Entry()
EndStructure
Global	RS_XorEm.RS_XorEm

;IncludePath	"..\Global\Include\Modules\"	; adapt path
IncludePath	"Include\Modules\"

XIncludeFile	"Tools_Module.pbi"
XIncludeFile	"Font_Module.pbi"
XIncludeFile	"RTF_Module.pbi"
XIncludeFile	"GDIP_Module.pbi"
XIncludeFile	"IFF_Module.pbi"
XIncludeFile	"XorCrypt_Module.pbi"

Procedure	SizeWindowHandler()

	Protected	iy, iw, ih

	If	IsWindow(#W_ID)	=	0	:	ProcedureReturn	:	EndIf

	iw	=	WindowWidth(#W_ID)
	ih	=	WindowHeight(#W_ID)

	iw	-	8

	ResizeGadget(#G_Text, #PB_Ignore, #PB_Ignore, iw, ih - (4 + GadgetHeight(#G_Save) + 16))

	If	IsGadget(#G_HexText)
		ResizeGadget(#G_HexHead, #PB_Ignore, #PB_Ignore, iw, #PB_Ignore)
		ResizeGadget(#G_HexText, #PB_Ignore, #PB_Ignore, iw, ih - (GadgetHeight(#G_Save) + GadgetHeight(#G_HexHead) + 2 + 16 + 4))
	EndIf

	ih	=	GadgetHeight(#G_Text)

	If	IsGadget(#G_HtmText)
		ResizeGadget(#G_HtmText, #PB_Ignore, #PB_Ignore, iw, ih)
	EndIf

	iy	=	WindowHeight(#W_ID) - (GadgetHeight(#G_Save) + 10)

	If	GadgetY(#G_Save)	<>	iy
		ResizeGadget(#G_Save,	#PB_Ignore, iy, #PB_Ignore, #PB_Ignore)
		ResizeGadget(#G_Abort,	#PB_Ignore, iy, #PB_Ignore, #PB_Ignore)
		iy	+	(GadgetHeight(#G_Save)	-	GadgetHeight(#G_IsUNI))	/	2
		ResizeGadget(#G_IsUNI, #PB_Ignore, iy, #PB_Ignore, #PB_Ignore)
		ResizeGadget(#G_IsUT8, #PB_Ignore, iy, #PB_Ignore, #PB_Ignore)
		ResizeGadget(#G_IsASC, #PB_Ignore, iy, #PB_Ignore, #PB_Ignore)
		ResizeGadget(#G_IsRTF, #PB_Ignore, iy, #PB_Ignore, #PB_Ignore)
		ResizeGadget(#G_IsHTM, #PB_Ignore, iy, #PB_Ignore, #PB_Ignore)
		ResizeGadget(#G_IsHEX, #PB_Ignore, iy, #PB_Ignore, #PB_Ignore)
		ResizeGadget(#G_IsPIC, #PB_Ignore, iy, #PB_Ignore, #PB_Ignore)
	EndIf

	If	IsGadget(#G_UniText)	And	(GadgetWidth(#G_UniText)	<>	iw	Or	GadgetHeight(#G_UniText)	<>	ih)
		ResizeGadget(#G_UniText, #PB_Ignore, #PB_Ignore, iw, ih)
	EndIf
	If	IsGadget(#G_RtfText)	And	(GadgetWidth(#G_RtfText)	<>	iw	Or	GadgetHeight(#G_RtfText)	<>	ih)
		ResizeGadget(#G_RtfText, #PB_Ignore, #PB_Ignore, iw, ih)
	EndIf
	If	IsGadget(#G_PicArea)	And	(GadgetWidth(#G_PicArea)	<>	iw	Or	GadgetHeight(#G_PicArea)	<>	ih)
		ResizeGadget(#G_PicArea, #PB_Ignore, #PB_Ignore, iw, ih)
	EndIf

EndProcedure

Procedure	Callback(Percent)

	Protected	iWait.q

	With	RS_XorEm

		If	Percent	<>	GetGadgetState(#G_CallBytes)

			iWait	=	ElapsedMilliseconds()

			SetGadgetState(#G_CallBytes, Percent)

			If	GetGadgetState(#G_CallAbort)
				If	Tools::InfoRequest("XorEm - Abort", "Really abort en-/decryption of all files?", "Back;Abort")	=	1
					SetGadgetState(#G_CallBytes, 100)
					SetGadgetState(#G_CallTotal, ListSize(\RS_Entry()))
					\IsAbort	=	#True
				Else
					SetGadgetState(#G_CallAbort, 0)
				EndIf
			EndIf

			While	WindowEvent()	:	Wend

			\iTime	+	(ElapsedMilliseconds()	-	iWait)

		EndIf

		ProcedureReturn	\IsAbort	; GetGadgetState(#G_CallAbort)

	EndWith

	; 	If	GetAsyncKeyState_(#VK_ESCAPE)	&	$8000
	; 		ClearList(FileName())
	; 		ProcedureReturn	1
	; 	EndIf

	;ProcedureReturn	0

EndProcedure

Procedure	File_PIC()

	Protected	w, h

	If	IsGadget(#G_PicArea)	And	IsGadget(#G_PicShow)
		HideGadget(#G_PicArea, 0)
		HideGadget(#G_PicShow, 0)
		ProcedureReturn
	EndIf

	If	XorCrypt::RS_XorCrypt\Length	<=	#Null	:	ProcedureReturn	:	EndIf

	With	RS_XorEm

		If	\iImage	And	IsImage(\iImage)	:	FreeImage(\iImage)	:	EndIf

		; GDIP Image
		\iImage	=	GDIP::Catch(#PB_Any, XorCrypt::RS_XorCrypt\Memory, XorCrypt::RS_XorCrypt\Length, 1)

		; IFF Image?
		If	\iImage	<=	#Null	; Error GDIP?
			\iImage	=	IFF::Catch(#PB_Any, XorCrypt::RS_XorCrypt\Memory, XorCrypt::RS_XorCrypt\Length)
		EndIf

		If	\iImage
			w	=	ImageWidth(\iImage)
			h	=	ImageHeight(\iImage)
		EndIf

		ScrollAreaGadget(#G_PicArea, 4, 4, WindowWidth(#W_ID)-8, GadgetHeight(#G_Text), w, h, #PB_ScrollArea_Center|#PB_ScrollArea_BorderLess)
		If	\iImage	And	IsImage(\iImage)
			ImageGadget(#G_PicShow, 0, 0, 0, 0, ImageID(\iImage))
		EndIf
		CloseGadgetList()

		SetWindowLongPtr_(GadgetID(#G_PicArea), #GWL_EXSTYLE, GetWindowLongPtr_(GadgetID(#G_PicArea), #GWL_EXSTYLE) & (~#WS_EX_CLIENTEDGE))
		SetWindowPos_(GadgetID(#G_PicArea), 0, 0, 0, 0, 0, #SWP_SHOWWINDOW | #SWP_NOZORDER | #SWP_NOSIZE | #SWP_NOMOVE | #SWP_FRAMECHANGED)

		ProcedureReturn	\iImage

	EndWith

EndProcedure
Procedure	File_HEX()

	If	IsGadget(#G_HexText)
		HideGadget(#G_HexHead, 0)
		HideGadget(#G_HexText, 0)
		ProcedureReturn
	EndIf

 	If	XorCrypt::RS_XorCrypt\Length	<=	#Null	:	ProcedureReturn	:	EndIf

	Protected	*iMemory.Ascii, *iBuffer.Character, *iFinish, *hG
	Protected	*TempMemory, *TempBuffer, t$, h$, i, iOffset.q, iNumber, cr.CHARRANGE

	StringGadget(#G_HexHead, 4, 4, WindowWidth(#W_ID) - 8, 13,"", #PB_String_BorderLess|#PB_String_ReadOnly);|#ES_CENTER)
	SetGadgetColor(#G_HexHead, #PB_Gadget_BackColor, #Black)
	SetGadgetColor(#G_HexHead, #PB_Gadget_FrontColor,#White)

	StringGadget(#G_HexText, 4, GadgetY(#G_HexHead) + GadgetHeight(#G_HexHead) + 2, WindowWidth(#W_ID) - 8, GadgetHeight(#G_Text) - (GadgetY(#G_HexHead) + GadgetHeight(#G_HexHead) + 2), #Null$, #PB_String_BorderLess|#PB_String_ReadOnly|#ES_MULTILINE|#ES_AUTOVSCROLL|#WS_VSCROLL);|#ES_CENTER)
	SetGadgetColor(#G_HexText, #PB_Gadget_BackColor, #White)
	SetGadgetColor(#G_HexText, #PB_Gadget_FrontColor,#Black)

	*hG	=	GadgetID(#G_HexText)
	While	WindowEvent()	:	Wend	:	Delay(8)

	If	Font::Is(#MEMFONT_TEXT)
		SendMessage_(GadgetID(#G_HexHead), #WM_SETFONT, Font::ID(), 1)	; Header
		SendMessage_(*hG, #WM_SETFONT, Font::ID(), 1)	; Text (Editor)
	EndIf

	t$	=	StrF(100.0 / XorCrypt::RS_XorCrypt\Length * Tools::Min(#BUFFER_SIZE, XorCrypt::RS_XorCrypt\Length), 2)
	t$	=	RTrim(t$, "0")
	t$	=	RTrim(t$, ".")
	t$	=	PeekS(?l_hex)	+	#TAB$ + t$ + "%"
	SendMessage_(GadgetID(#G_HexHead), #EM_REPLACESEL, 0, @t$)

	If	XorCrypt::RS_XorCrypt\Length	<	#BUFFER_SIZE
		iNumber	=	XorCrypt::RS_XorCrypt\Length
	Else
		iNumber	=	#BUFFER_SIZE
	EndIf

	*TempMemory	=	AllocateMemory(iNumber)
	*TempBuffer	=	AllocateMemory(iNumber * (#BUFFER_CHAR * 4 + 2 + 9 + 2) * SizeOf(Character))

	SendMessage_(*hG, #WM_SETREDRAW, 0, 0)	; no update of gadget for fast insert text

	CopyMemory(XorCrypt::RS_XorCrypt\Memory, *TempMemory, iNumber)	; max. #BUFFER_SIZE

	*iMemory	=	*TempMemory
	*iBuffer	=	*TempBuffer
	*iFinish	=	*TempMemory	+	iNumber

	While	*iMemory	<	*iFinish

		i	=	#Null
		t$	=	#Null$

		h$	=	RSet(Hex(iOffset), 8, "0") + "  "

		; convert to hex 76 chars -> : "00017B60  31 30 30 2C 57 3D 31 36 2C 4D 3D 73 74 65 72 65  100,W=16,M=stere"
		While	i	<	#BUFFER_CHAR	And	*iMemory	<	*iFinish

			If	*iMemory\a	<=	$F	:	h$	+	"0"	:	EndIf
			h$	+	Hex(*iMemory\a, #PB_Ascii)	+	" "

			If	*iMemory\a	<=	126	And	*iMemory\a	>=	32
				t$	+	Chr(*iMemory\a)
			Else
				t$	+	"."
			EndIf

			*iMemory	+	SizeOf(Ascii)
			i			+	1

		Wend

		; create asc-text
		If	Len(h$)	<=	3 * #BUFFER_CHAR + 10	:	h$	=	LSet(h$, 3 * #BUFFER_CHAR + 10, " ")	:	EndIf
		h$	+	" "	+	t$	+	#CRLF$
		PokeS(*iBuffer, h$, -1, #PB_String_NoZero)

		*iBuffer	+	StringByteLength(h$)
		iOffset	+	#BUFFER_CHAR

	Wend

	*iBuffer	+	SizeOf(Character)
	*iBuffer\c	=	#Null	; always zero at last buffer-position
	SendMessage_(*hG, #EM_REPLACESEL, 0, *TempBuffer)	; insert text at current cursor-pos

	While	WindowEvent()	:	Wend

	FreeMemory(*TempMemory)
	FreeMemory(*TempBuffer)

	SendMessage_(*hG, #WM_SETREDRAW, 1, 0)	; activate redraw
	SendMessage_(*hG, #EM_SETSEL, 0, 0)		; cursor on pos 0,0
	InvalidateRect_(*hG, 0, #True)			; redraw text

EndProcedure
Procedure	File_RTF()

	Protected	st.SETTEXTEX, x

	If	IsGadget(#G_RtfText)
		HideGadget(#G_RtfText, 0)
		ProcedureReturn
	EndIf

 	If	XorCrypt::RS_XorCrypt\Length	<=	#Null	:	ProcedureReturn	:	EndIf

 	RTF::Gadget(#G_RtfText, 4, 4, WindowWidth(#W_ID)-8, GadgetHeight(#G_Text), #Null$, #PB_Editor_ReadOnly|#PB_Editor_WordWrap)

 	SetGadgetColor(#G_RtfText, #PB_Gadget_BackColor, #White)
 	SetGadgetColor(#G_RtfText, #PB_Gadget_FrontColor,#Black)

 	If	XorCrypt::RS_XorCrypt\Memory\l	=	#ID_RTF

 		RTF::Catch(XorCrypt::RS_XorCrypt\Memory, #G_RtfText)

 	Else

 		If	Font::Is(#MEMFONT_TEXT)
 			SendMessage_(GadgetID(#G_RtfText), #WM_SETFONT, Font::ID(), 1)	; Text only
 		EndIf

 		x	=	12
		SendMessage_(GadgetID(#G_RtfText), #EM_SETTABSTOPS, 1, @x)

 		st\flags		=	#ST_DEFAULT
 		st\codepage	=	#CP_UTF8
 		SendMessage_(GadgetID(#G_RtfText), #EM_SETTEXTEX, @st, XorCrypt::RS_XorCrypt\Memory)

 	EndIf

 EndProcedure
Procedure	File_UNI()

	Protected	st.SETTEXTEX

	If	IsGadget(#G_UniText)
		HideGadget(#G_UniText, 0)
		ProcedureReturn
	EndIf

 	If	XorCrypt::RS_XorCrypt\Length	<=	#Null	:	ProcedureReturn	:	EndIf

 	EditorGadget(#G_UniText, 4, 4, WindowWidth(#W_ID)-8, GadgetHeight(#G_Text), #PB_Editor_ReadOnly|#PB_Editor_WordWrap)

 	SetGadgetColor(#G_UniText, #PB_Gadget_BackColor, #White)
 	SetGadgetColor(#G_UniText, #PB_Gadget_FrontColor,#Black)

 	st\flags		=	#ST_UNICODE
 	st\codepage	=	#CP_WINUNICODE
 	SendMessage_(GadgetID(#G_UniText), #EM_SETTEXTEX, @st, XorCrypt::RS_XorCrypt\Memory)

EndProcedure
Procedure	File_HTM()

	If	IsGadget(#G_HtmText)
		HideGadget(#G_HtmText, 0)
		ProcedureReturn
	EndIf

 	If	XorCrypt::RS_XorCrypt\Length	<=	#Null	:	ProcedureReturn	:	EndIf

 	WebGadget(#G_HtmText, 4, 4, WindowWidth(#W_ID)-8, GadgetHeight(#G_Text), #Null$, #PB_Web_Edge)

 	SetGadgetItemText(#G_HtmText, #PB_Web_HtmlCode, PeekS(XorCrypt::RS_XorCrypt\Memory, Tools::Min(999000,XorCrypt::RS_XorCrypt\Length), #PB_Ascii))

EndProcedure
Procedure	File_View(File$)

	Protected	i, x, y, t$, bh, bw
	Protected	iRetVal, iGadget, iFlags, iLength.q

	Static	iGadSet, w, h

	t$	=	"Save;Cancel"	:	Tools::GetTextSize(t$)
	bw	=	Tools::TextSizeWidth()	+	12	:	If	bw	<	Tools::#B_W	:	bw	=	Tools::#B_W	:	EndIf
	bh	=	Tools::TextSizeHeight()	+	8	:	If	bh	<	Tools::#B_H	:	bh	=	Tools::#B_H	:	EndIf

	If	w	<=	0	Or	h	<=	0
		w	=	#W_W
		h	=	#W_H
	EndIf

	iFlags	=	#PB_Window_SystemMenu|#PB_Window_Invisible|#PB_Window_SizeGadget|#PB_Window_MaximizeGadget|#PB_Window_MinimizeGadget

	; *** Restore request-position ***
	If	Tools::RS_WPOS\cx	<=	0	Or	Tools::RS_WPOS\cy	<=	0
		iFlags	|	#PB_Window_ScreenCentered
	Else
		x	=	Tools::RS_WPOS\cx	-	w	/	2
		y	=	Tools::RS_WPOS\cy	-	h	/	2
	EndIf

	OpenWindow(#W_ID, x, y, w, h, File$ + " - " + Tools::StrSize(XorCrypt::RS_XorCrypt\Length), iFlags)
	WindowBounds(#W_ID, #W_W, #W_H, #PB_Ignore, #PB_Ignore)

	StringGadget(#G_Text, 4, 4, WindowWidth(#W_ID)-8, WindowHeight(#W_ID)-(4 + bh + 16), #Null$, #PB_String_BorderLess|#ES_READONLY|#ES_MULTILINE|#ES_AUTOVSCROLL|#WS_VSCROLL|#WS_HSCROLL)
	SetGadgetColor(#G_Text, #PB_Gadget_BackColor, #White)
	SetGadgetColor(#G_Text, #PB_Gadget_FrontColor,#Black)

	If	Font::Is(#MEMFONT_TEXT)	=	0
		Font::Init(#MEMFONT_TEXT, PeekS(?e_mon), ?l_mon, ?e_mon, 8)
	EndIf
	If	Font::Is(#MEMFONT_TEXT)
		SendMessage_(GadgetID(#G_Text), #WM_SETFONT, Font::ID(), 1)	; Text
	EndIf

	x	=	12	:	SendMessage_(GadgetID(#G_Text), #EM_SETTABSTOPS, 1, @x)

	x	=	4	:	y	=	WindowHeight(#W_ID) - (bh + 10)

	ButtonGadget(#G_Save,	x, y, bw, bh, StringField(t$, 1, ";"))	:	x	+	GadgetWidth(#G_Save)		+	4
	ButtonGadget(#G_Abort,	x, y, bw, bh, StringField(t$, 2, ";"))	:	x	+	GadgetWidth(#G_Abort)	+	16

	Tools::GetTextSize("X")	:	;y	+	(bh	-	Tools::TextSizeHeight())	/	2

	t$	=	"UTF8 "		:	Tools::GetTextSize(t$)	:	OptionGadget(#G_IsUT8, x, y, Tools::TextSizeWidth() + 20, bh, t$)	:	x	+	GadgetWidth(#G_IsUT8)
	t$	=	"ASCII "		:	Tools::GetTextSize(t$)	:	OptionGadget(#G_IsASC, x, y, Tools::TextSizeWidth() + 20, bh, t$)	:	x	+	GadgetWidth(#G_IsASC)
	t$	=	"Unicode "	:	Tools::GetTextSize(t$)	:	OptionGadget(#G_IsUNI, x, y, Tools::TextSizeWidth() + 20, bh, t$)	:	x	+	GadgetWidth(#G_IsUNI)
	t$	=	"RTF "		:	Tools::GetTextSize(t$)	:	OptionGadget(#G_IsRTF, x, y, Tools::TextSizeWidth() + 20, bh, t$)	:	x	+	GadgetWidth(#G_IsRTF)
	t$	=	"HTM "		:	Tools::GetTextSize(t$)	:	OptionGadget(#G_IsHTM, x, y, Tools::TextSizeWidth() + 20, bh, t$)	:	x	+	GadgetWidth(#G_IsHTM)
	t$	=	"HEX "		:	Tools::GetTextSize(t$)	:	OptionGadget(#G_IsHEX, x, y, Tools::TextSizeWidth() + 20, bh, t$)	:	x	+	GadgetWidth(#G_IsHEX)
	t$	=	"Picture "	:	Tools::GetTextSize(t$)	:	OptionGadget(#G_IsPIC, x, y, Tools::TextSizeWidth() + 20, bh, t$)	;:	x	+	GadgetWidth(#G_IsHEX)

	For	i	=	#Gadget_Start	To	#Gadget_End
		If	IsGadget(i)
			If	GadgetType(i)	<>	#PB_GadgetType_Button	And	GadgetType(i)	<>	#PB_GadgetType_Option	And	GadgetType(i)	<>	#PB_GadgetType_Image
				HideGadget(i, 1)
			EndIf
		EndIf
	Next

	Select	iGadSet
		Case	#G_IsUNI	:	File_UNI()
		Case	#G_IsRTF	:	File_RTF()
		Case	#G_IsHTM	:	File_HTM()
		Case	#G_IsHEX	:	File_HEX()
		Case	#G_IsPIC	:	File_PIC()
		Case	#G_IsASC
			HideGadget(#G_Text, 0)
			SetGadgetText(#G_Text, PeekS(XorCrypt::RS_XorCrypt\Memory, -1, #PB_Ascii))
		Default
			iGadSet	=	#G_IsUT8
			HideGadget(#G_Text, 0)
			SetGadgetText(#G_Text, PeekS(XorCrypt::RS_XorCrypt\Memory, -1, #PB_UTF8))
	EndSelect

	SetGadgetState(iGadSet, 1)

	ShowWindow_(WindowID(#W_ID), #SW_NORMAL)
	SetForegroundWindow_(WindowID(#W_ID))

	;BindEvent(#PB_Event_SizeWindow, @SizeWindowHandler(), #W_ID)

	Repeat
		Select	WaitWindowEvent()
			Case	#PB_Event_Gadget

				iGadget	=	EventGadget()

				If	iGadget	<>	iGadSet	And	GadgetType(iGadget)	<>	#PB_GadgetType_String	And	GadgetType(iGadget)	<>	#PB_GadgetType_Image

					For	i	=	#Gadget_Start	To	#Gadget_End
						If	IsGadget(i)	And	i	<>	iGadget
							If	GadgetType(i)	<>	#PB_GadgetType_Button	And	GadgetType(i)	<>	#PB_GadgetType_Option	And	GadgetType(i)	<>	#PB_GadgetType_Image
								HideGadget(i, 1)
							EndIf
						EndIf
					Next

					Select	iGadget
						Case	#G_IsASC	:	iGadSet	=	#G_IsASC	:	HideGadget(#G_Text, 0)	:	SetGadgetText(#G_Text, PeekS(XorCrypt::RS_XorCrypt\Memory, -1, #PB_Ascii))
						Case	#G_IsUT8	:	iGadSet	=	#G_IsUT8	:	HideGadget(#G_Text, 0)	:	SetGadgetText(#G_Text, PeekS(XorCrypt::RS_XorCrypt\Memory, -1, #PB_UTF8))
						Case	#G_IsUNI	:	iGadSet	=	#G_IsUNI	:	File_UNI()
						Case	#G_IsRTF	:	iGadSet	=	#G_IsRTF	:	File_RTF()
						Case	#G_IsHTM	:	iGadSet	=	#G_IsHTM	:	File_HTM()
						Case	#G_IsHEX	:	iGadSet	=	#G_IsHEX	:	File_HEX()
						Case	#G_IsPIC	:	iGadSet	=	#G_IsPIC	:	File_PIC()
						Case	#G_Abort	:	Break
						Case	#G_Save	:	iRetVal	=	#True	:	Break	; Save?
					EndSelect

				EndIf

			Case	#PB_Event_SizeWindow
				SizeWindowHandler()

			Case	#PB_Event_CloseWindow
				Break

		EndSelect
	ForEver

	w	=	WindowWidth(#W_ID)	:	Tools::RS_WPOS\cx	=	WindowX(#W_ID)	+	w	/	2
	h	=	WindowHeight(#W_ID)	:	Tools::RS_WPOS\cy	=	WindowY(#W_ID)	+	h	/	2

	CloseWindow(#W_ID)

	ProcedureReturn	iRetVal	; #True = Save

EndProcedure

Procedure	XorEm_About()
	Tools::InfoRequest("XorEm - About",
	                   "XorEm v" + #ID_VER$	+	" ("	+	#ID_XOS$	+	")"	+
	                   "|File en-/decryption with a custum xor-crypt-engine"		+
	                   "||Peace^TST"	+
	                   "|Coded in PureBasic v" + StrF(#PB_Compiler_Version/100, 2)	+	" ["	+	#ID_COMPILER$	+	"]"	+
	                   FormatDate("|Compiled %dd.%mm.%yyyy %hh:%ii:%ss", #PB_Compiler_Date)	+
	                   "||Includes:"	+
	                   "|"	+ XorCrypt::#ID_NAME$+
	                   "|"	+ Tools::#ID_NAME$	+
	                   "|"	+ Font::#ID_NAME$		+
	                   "|"	+ RTF::#ID_NAME$		+
	                   "|"	+ GDIP::#ID_NAME$		+
	                   "|"	+ IFF::#ID_NAME$		+
	                   "||Freeware & Opensource"	+
	                   "|https://codeberg.org/Testaware/XorEm.git",
	                   "Back", 112)
EndProcedure
Procedure	XorEm_Free()

		XorCrypt::Free()

		With	RS_XorEm
			If	\iImage	And	IsImage(\iImage)
				FreeImage(\iImage)
			EndIf
			\iImage	=	#Null
		EndWith

EndProcedure
Procedure	XorEm_Crypt(File$, Password$, Mode=0)

	; En-/Decrypt single file with password

	; Return:	#True	=	Save as

	Protected	iRetVal, Mode$

	XorCrypt::Free()
	XorCrypt::SetPassword(Password$)

	If	File$	=	""	Or	Password$	=	""	:	ProcedureReturn	#False	:	EndIf

	If	Mode
		Mode$	=	"encrypted"
	Else
		Mode$	=	"decrypted"
	EndIf

	If	XorCrypt::Load(File$)	=	XorCrypt::#XORCRYPT_ERR_OK

		Select	Tools::InfoRequest("XorEm - Done", "File has been successfully " + Mode$ + ".||" + File$, "Cancel;Preview;Save as")	; 0;1;2
			Case	1	; Preview
				iRetVal	=	File_View(File$)	; #True = Save
			Case	2	; Save as
				iRetVal	=	#True
		EndSelect

	Else

		Tools::InfoRequest("XorEm - Error", "The file could not be " + Mode$ + "!||" + File$, "Cancel")

	EndIf

	ProcedureReturn	iRetVal

EndProcedure
Procedure	XorEm_Single(File$)

	Protected	IsXOR, IsOK, i, Mode$, Password$

	Static	Save$

	If	Len(File$)	<	4	:	ProcedureReturn	:	EndIf

	If	FileSize(File$)	<=	#Null
		Tools::InfoRequest("XorEm - Error", "File not found!||" + File$)
		ProcedureReturn
	EndIf

	IsXOR	=	XorCrypt::IsCrypted(File$)

	If	IsXOR	=	XorCrypt::#XORCRYPT_ERR_OK
		Mode$	=	"Decrypt"
	Else
		Mode$	=	"Encrypt"
	EndIf

	Password$	=	Tools::PasswordRequest("XorEm - Password", Mode$ + " file:||" + File$ + "||Enter password:", XorCrypt::RS_XorCrypt\Password$)

	XorCrypt::SetPassword(Password$)
	XorCrypt::SetCallback(#Null)

	If	Password$	=	""	:	ProcedureReturn	:	EndIf

	Save$	=	File$

	IsOK	=	XorEm_Crypt(Save$, Password$, IsXOR)	; #True = save as

	If	IsOK

		i	=	PathMatchSpec_(Save$, "*.xor")

		If	IsXOR	=	XorCrypt::#XORCRYPT_ERR_NOTCRYPTED
			If	i	=	0
				Save$	+	".xor"
			EndIf
		ElseIf	i	; Decrypted?
			Save$	=	Left(Save$, Len(Save$) - 4)
		EndIf

		Save$	=	SaveFileRequester("Save as " + LCase(Mode$) + "ed file", Save$, "All files|*.*|XOR - Encrypted|*.xor", Bool(IsXOR<>#Null))

		If	Save$

			If	FileSize(Save$)	>	0
				IsOK	=	Tools::InfoRequest("XorEm - Info", "File already exist, overwrite?||" + Save$, "Cancel;Overwrite")	; 0;1
			EndIf

			If	IsOK

				If	XorCrypt::Save(Save$, IsXOR)	<=	#Null	; bytesize-test
					Tools::InfoRequest("XorEm - Error", "The file could not be correctly saved!||" + Save$, "Cancel")
				Else
					If	Tools::InfoRequest("XorEm - Done", "The file is " + LCase(Mode$) + "ed and saved!||"	+ Save$, "OK;Path")	; 0;1
						Tools::Browse(Save$)
					EndIf
				EndIf

			EndIf
		EndIf

	EndIf

EndProcedure
Procedure	XorEm_Multi()

	If	ListSize(RS_XorEm\RS_Entry())	=	0	:	ProcedureReturn	:	EndIf

	Protected	iW, t$, IsXOR, IsOK, IsERR, i, Mode$, Password$, iFlags, w, h, x, y
	Protected	iCountEncrypt, iCountDecrypt, iErrorEncrypt, iErrorDecrypt
	Protected	iSize.q, iSizeDecrypt.q, iSizeEncrypt.q, iWait.q

	Static	Path$

	; *** select path for output
	t$	=	PathRequester("Select a path to save all en-/decrypted files:", Path$)	:	If	t$	=	""	:	ProcedureReturn	-1	:	EndIf

	If	FileSize(t$)	<>	-2
		Tools::InfoRequest("XorEm - Error", "Path not found!||" + t$)
		ProcedureReturn	-1
	EndIf

	Path$	=	t$

	; *** password for all files (en-/decryption)
	Password$	=	Tools::PasswordRequest("XorEm - Password",
	         	 	                       "Multi en-/decrypt " + Tools::StrVal(ListSize(RS_XorEm\RS_Entry())) + " selected files (" + Tools::StrSize(RS_XorEm\iTotalSize) + ") to path||" + Path$ + "||Enter password:",
	         	 	                       XorCrypt::RS_XorCrypt\Password$)

	If	Password$	=	""	:	ProcedureReturn	:	EndIf

	; *** Restore request-position ***
	w	=	400
	h	=	104
	iFlags	=	#PB_Window_SystemMenu|#PB_Window_Invisible
	If	Tools::RS_WPOS\cx	<=	0	Or	Tools::RS_WPOS\cy	<=	0
		x	=	0
		y	=	0
		iFlags	|	#PB_Window_ScreenCentered
	Else
		x	=	Tools::RS_WPOS\cx	-	w	/	2
		y	=	Tools::RS_WPOS\cy	-	h	/	2
	EndIf

	; *** state of en-/decryption
	iW	=	OpenWindow(#PB_Any, x, y, w, h, "XorEm - Multi", iFlags)

	w	=	WindowWidth(iW) - 8	:	y	=	4

	TextGadget(#G_CallFile, 4, y, w, 20, "", #PB_Text_Center)	:	y	+	24
	ProgressBarGadget(#G_CallBytes, 4, y, w, 20, 0, 100)			:	y	+	24
	ProgressBarGadget(#G_CallTotal, 4, y, w, 20, 0, ListSize(RS_XorEm\RS_Entry()) - 1)	:	y	+	24
	ButtonGadget(#G_CallAbort, (w + 8 - 64) / 2, y, 64, 24, "Abort", #PB_Button_Toggle)

	XorCrypt::SetPassword(Password$)
	XorCrypt::SetCallback(@Callback())

	ShowWindow_(WindowID(iW), #SW_NORMAL)
	SetForegroundWindow_(WindowID(iW))
	StickyWindow(iW, #True)

	With	RS_XorEm

		\IsAbort	=	#False
		\iTime	=	ElapsedMilliseconds()

		ForEach	\RS_Entry()

			SetGadgetState(#G_CallTotal, ListIndex(\RS_Entry()))
			While	WindowEvent()	:	Wend	;:	Delay(8)

			\RS_Entry()\Save$	=	Path$	+	GetFilePart(\RS_Entry()\File$)

			IsERR	=	#False
			IsXOR	=	XorCrypt::IsCrypted(\RS_Entry()\File$, 1)

			Select	IsXOR
				Case	XorCrypt::#XORCRYPT_ERR_OK
					Mode$	=	"Decrypt"
					iCountDecrypt	+	1
					iSizeDecrypt	+	\RS_Entry()\iSize
				Case	XorCrypt::#XORCRYPT_ERR_NOTCRYPTED
					Mode$	=	"Encrypt"
					iCountEncrypt	+	1
					iSizeEncrypt	+	\RS_Entry()\iSize
				Case	XorCrypt::#XORCRYPT_ERR_PASSWORD
					; wrong password
					iWait	=	ElapsedMilliseconds()
					iErrorDecrypt	+	1
					i	=	Tools::InfoRequest("XorEm - Error", "Wrong password!|The file could not be decrypted.||" + \RS_Entry()\File$, "Next;Cancel")
					\iTime	+	(ElapsedMilliseconds()	-	iWait)
					If	i	<>	0	:	Break	:	EndIf
					Continue
				Default
					iWait	=	ElapsedMilliseconds()
					i	=	Tools::InfoRequest("XorEm - Error", "The file could not be correctly loaded!||" + \RS_Entry()\File$, "Next;Cancel")
					If	IsXOR	=	XorCrypt::#XORCRYPT_ERR_OK
						iErrorDecrypt	+	1
					Else
						iErrorEncrypt	+	1
					EndIf
					\iTime	+	(ElapsedMilliseconds()	-	iWait)
					If	i	<>	0	:	Break	:	EndIf
					Continue
			EndSelect

			SetGadgetText(#G_CallFile, Tools::StrVal(ListIndex(\RS_Entry()) + 1) + "/" + Tools::StrVal(ListSize(\RS_Entry())) + " - " + Mode$ + ": " + GetFilePart(\RS_Entry()\File$) + " - " + Tools::StrSize(\RS_Entry()\iSize))

			i	=	PathMatchSpec_(\RS_Entry()\Save$, "*.xor")

			If	IsXOR	=	XorCrypt::#XORCRYPT_ERR_NOTCRYPTED
				If	i	=	0
					\RS_Entry()\Save$	+	".xor"
				EndIf
			ElseIf	i	; #XORCRYPT_ERR_OK = Decrypted?
				\RS_Entry()\Save$	=	Left(\RS_Entry()\Save$, Len(\RS_Entry()\Save$) - 4)
			EndIf

			If	XorCrypt::Load(\RS_Entry()\File$)	=	XorCrypt::#XORCRYPT_ERR_OK
				If	\IsAbort	=	0
					iWait	=	ElapsedMilliseconds()
					If	XorCrypt::Save(\RS_Entry()\Save$, IsXOR)	<=	0	; ERROR?
						IsERR	=	#True
					EndIf
					\iTime	+	(ElapsedMilliseconds()	-	iWait)
				EndIf
			Else
				IsERR	=	#True
			EndIf

			SetGadgetState(#G_CallBytes, 100)

			XorEm_Free()

			; *** Abort ? ***
			If	\IsAbort
				Break
			EndIf

			; Error?
			If	IsERR
				If	IsXOR	=	XorCrypt::#XORCRYPT_ERR_OK
					iErrorDecrypt	+	1
				Else
					iErrorEncrypt	+	1
				EndIf
				iWait	=	ElapsedMilliseconds()
				i	=	Tools::InfoRequest("XorEm - Error", "The file could not be " + LCase(Mode$) + "ed!||Input: " + \RS_Entry()\File$ + "|Output: " + \RS_Entry()\Save$, "Next;Cancel")
				If	i	<>	0	:	Break	:	EndIf	:	\iTime	+	(ElapsedMilliseconds()	-	iWait)
			EndIf

		Next

		\iTime	=	ElapsedMilliseconds()	-	\iTime

	EndWith

	Tools::RS_WPOS\cx	=	WindowX(iW)	+	WindowWidth(iW)	/	2
	Tools::RS_WPOS\cy	=	WindowY(iW)	+	WindowHeight(iW)	/	2

	CloseWindow(iW)

	t$	=	""

	If	iCountEncrypt
		t$	+	"Encrypted files: " + Tools::StrVal(iCountEncrypt)	+	" - Bytes: "	+	Tools::StrSize(iSizeEncrypt)	+	" - Errors: "	+	Tools::StrVal(iErrorEncrypt)	+	"|"
	EndIf
	If	iCountDecrypt
		t$	+	"Decrypted files: " + Tools::StrVal(iCountDecrypt)	+	" - Bytes: "	+	Tools::StrSize(iSizeDecrypt)	+	" - Errors: "	+	Tools::StrVal(iErrorDecrypt)
	EndIf

	t$	=	Trim(t$, "|")

	If	iCountEncrypt	And	iCountDecrypt
		t$	+	"||Total files: "	+ Tools::StrVal(iCountEncrypt + iCountDecrypt)	+
		  	 	" - Bytes: "		+ Tools::StrSize(iSizeEncrypt + iSizeDecrypt)	+
		  	 	" - Errors: "		+ Tools::StrVal(iErrorEncrypt + iErrorDecrypt)
	EndIf

	t$	+	"||Elapsed: "	+ Tools::StrTime(RS_XorEm\iTime, 1)	+	" - Speed: "	+ Tools::StrSize((iSizeEncrypt + iSizeDecrypt) / (RS_XorEm\iTime * 0.001), 2) + "/s"

	t$	=	Trim(t$, "|")

	If	Tools::InfoRequest("XorEm - Done", t$, "OK;Path")	=	1	; OK=0;Path=1
		RunProgram(Path$)
	EndIf

EndProcedure

Define	File$			=	ProgramParameter(0)
Define	Password$	=	ProgramParameter(1)
Define	t$	=	File$

; CMD: XorEm file [password]
XorCrypt::SetPassword(Password$)
XorEm_Single(File$)
XorEm_Free()

Repeat
	Select	Tools::InfoRequest("XorEm",
	      	                   "XorEm v" + #ID_VER$	+	" ("	+	#ID_XOS$	+	")"	+
	      	                   "|Tiny & fast file en-/decrypter"		+
	      	                   "||Usage: XorEm filename [password]"	+
	      	                   "||Home:|https://testaware.wordpress.com",
	      	                   "About;Open;Exit", 128)

		Case	0	; *** About ***

			XorEm_About()

		Case	1	; *** Open ***

			With	RS_XorEm

				\IsAbort		=	#False
				\iTotalSize	=	#Null

				File$	=	OpenFileRequester("En-/Decrypt files", t$, "All files|*.*|XOR - Encrypted|*.xor", 0, #PB_Requester_MultiSelection)

				If	File$

					t$	=	File$

					While	File$
						AddElement(\RS_Entry())
						\RS_Entry()\File$	=	File$
						\RS_Entry()\iSize	=	FileSize(File$)
						\iTotalSize	+	\RS_Entry()\iSize
						File$	=	NextSelectedFileName()
					Wend

					If	ListSize(\RS_Entry())	>	1
						XorEm_Multi()
					ElseIf	ListSize(\RS_Entry())	=	1
						XorEm_Single(\RS_Entry()\File$)
					EndIf

					\IsAbort	=	#False
					ClearList(\RS_Entry())

					XorEm_Free()

				EndIf

			EndWith

		Default	; *** Exit ***

			Break

	EndSelect
ForEver

Font::Free(#PB_All)

End

DataSection
	l_mon:	:	IncludeBinary	"Fonts\" + #FONT$ + ".fon"	:	e_mon:	:	Data.s	#FONT$	; mono-font (Dina,Courier...)
	l_hex:	:	Data.s	"POSITION  00 01 02 03 04 05 06 07 08 09 0A 0B 0C 0D 0E 0F  0123456789ABCDEF  "
EndDataSection
; IDE Options = PureBasic 6.30 (Windows - x86)
; Folding = AAA5
; Optimizer
; EnableThread
; EnableXP
; DllProtection
; SharedUCRT
; UseIcon = Include\Project.ico
; Executable = XorEm.exe
; CompileSourceDirectory
; Compiler = PureBasic 6.30 (Windows - x64)