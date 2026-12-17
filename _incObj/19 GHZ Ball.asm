; ---------------------------------------------------------------------------

Obj19:
		moveq	#0,d0
		move.b	obRoutine(a0),d0
		move.w	GHZBall_Index(pc,d0.w),d1
		jmp	GHZBall_Index(pc,d1.w)
; ---------------------------------------------------------------------------

GHZBall_Index:	
		dc.w GHZBall_Init-GHZBall_Index				; 0
		dc.w GHZBall_Move_Angle-GHZBall_Index					; 2
		dc.w GHZBall_Move_Floor-GHZBall_Index					; 4
		dc.w GHZBall_Unload-GHZBall_Index					; 6
		dc.w GHZBall_CheckForPlayer-GHZBall_Index		; 8
; ---------------------------------------------------------------------------

GHZBall_Init:
		; general initialisation data
		move.b	#$18,obHeight(a0)
		move.b	#$C,obWidth(a0)	; interestingly the ball isnt as wide as it is tall for some reason
		
		; move the ball to the floor during the intialisation
		jsr	ObjectFall
		jsr	(ObjFloorDist).l
		tst.w	d1 ; test if the ball is on the floor
		bpl.s	+ ; if not, branch
		
		; more general initialisation data
		add.w	d1,obY(a0)
		move.w	#0,obVelY(a0)
		move.b	#8,obRoutine(a0)	; GHZBall_CheckForPlayer
        move.l	#Map_GBall,obMap(a0)
        move.w	#$43AA,obGfx(a0)
		move.b	#4,obRender(a0)
		move.b	#3,obPriority(a0)
		move.b	#$18,obActWid(a0) ; but then here it is???
		move.b	#1,obDelayAni(a0)
		jsr	GHZBall_Animate_I_Think
+
		rts
; ---------------------------------------------------------------------------

GHZBall_CheckForPlayer:
		; make the ball solid
		move.w	#$23,d1
		move.w	#$18,d2
		move.w	#$18,d3
		move.w	obX(a0),d4
		jsr	SolidObject
		
		; check if the ball is being pushed
		btst	#5,obStatus(a0)
		bne.s	GHZBall_BeingPushed	; if yes, branch
		
		; if the ball is not being pushed check if sonic is in front of the ball (i dont know how exactly this works if it were to be x flipped)
		move.w	(v_objspace+obX).w,d0
		sub.w	obX(a0),d0
		bcs.s	GHZBall_StayInPlace

GHZBall_BeingPushed:
		move.b	#2,obRoutine(a0)
		move.w	#$80,obInertia(a0)

GHZBall_StayInPlace:
		jsr	GHZBall_Animate_I_Think
		jsr	DisplaySprite
		bra.w	loc_5E2A
; ---------------------------------------------------------------------------

GHZBall_Move_Angle:
		btst	#1,obStatus(a0)
		bne.w	GHZBall_Move_Floor
		jsr	GHZBall_Animate_I_Think
		jsr	GHZBall_GetCurrentAngleAndSpeed
		jsr	SpeedToPos
		move.w	#$23,d1
		move.w	#$18,d2
		move.w	#$18,d3
		move.w	obX(a0),d4
		jsr	SolidObject
		bclr	#3,obStatus(a0)
		jsr	(Sonic_AnglePos).l
		cmpi.w	#$20,obX(a0)
		bcc.s	loc_5D70
		move.w	#$20,obX(a0)
		move.w	#$400,obInertia(a0)

loc_5D70:
		btst	#1,obStatus(a0)
		beq.s	loc_5D7E
		move.w	#$FC00,obVelY(a0)

loc_5D7E:
		jsr	DisplaySprite
		bra.w	loc_5E2A
; ---------------------------------------------------------------------------

GHZBall_Move_Floor:
		jsr	GHZBall_Animate_I_Think
		jsr	SpeedToPos
		move.w	#$23,d1
		move.w	#$18,d2
		move.w	#$18,d3
		move.w	obX(a0),d4
		jsr	SolidObject
		jsr	(GHZBall_Floor).l
		btst	#1,obStatus(a0)
		beq.s	loc_5DBE
		move.w	obVelY(a0),d0
		addi.w	#$28,d0
		move.w	d0,obVelY(a0)
		bra.s	loc_5DC0
; ---------------------------------------------------------------------------

loc_5DBE:
		nop	; what does this even mean here???? removed code????

loc_5DC0:
		jsr	DisplaySprite
		bra.w	loc_5E2A
; ---------------------------------------------------------------------------

GHZBall_Animate_I_Think:
		tst.b	obFrame(a0)
		beq.s	loc_5DD6
		move.b	#0,obFrame(a0)
		rts
; ---------------------------------------------------------------------------

loc_5DD6:
		move.b	obInertia(a0),d0
		beq.s	loc_5E02
		bmi.s	loc_5E0A
		subq.b	#1,obTimeFrame(a0)
		bpl.s	loc_5E02
		neg.b	d0
		addq.b	#8,d0
		bcs.s	loc_5DEC
		moveq	#0,d0

loc_5DEC:
		move.b	d0,obTimeFrame(a0)
		move.b	obDelayAni(a0),d0
		addq.b	#1,d0
		cmpi.b	#4,d0
		bne.s	loc_5DFE
		moveq	#1,d0

loc_5DFE:
		move.b	d0,obDelayAni(a0)

loc_5E02:
		move.b	obDelayAni(a0),obFrame(a0)
		rts
; ---------------------------------------------------------------------------

loc_5E0A:
		subq.b	#1,obTimeFrame(a0)
		bpl.s	loc_5E02
		addq.b	#8,d0
		bcs.s	loc_5E16
		moveq	#0,d0

loc_5E16:
		move.b	d0,obTimeFrame(a0)
		move.b	obDelayAni(a0),d0
		subq.b	#1,d0
		bne.s	loc_5E24
		moveq	#3,d0

loc_5E24:
		move.b	d0,obDelayAni(a0)
		bra.s	loc_5E02
; ---------------------------------------------------------------------------

loc_5E2A:
		move.w	obX(a0),d0	; get object position
		andi.w	#$FF80,d0	; round down to nearest $80
		move.w	(v_screenposx).w,d1 ; get screen position
		subi.w	#128,d1
		andi.w	#$FF80,d1
		sub.w	d1,d0		; approx distance between object and screen
		cmpi.w	#128+320+192,d0
		bhi.s	+
		bra.s	++
+
		jsr	DeleteObject
+	
		rts
; ---------------------------------------------------------------------------

GHZBall_Unload:
		jsr	DeleteObject
		rts
; ---------------------------------------------------------------------------

GHZBall_GetCurrentAngleAndSpeed:
		move.b	obAngle(a0),d0
		jsr	CalcSine
		move.w	d0,d2
		muls.w	#$38,d2
		asr.l	#8,d2
		add.w	d2,obInertia(a0)
		muls.w	obInertia(a0),d1
		asr.l	#8,d1
		move.w	d1,obVelX(a0)
		muls.w	obInertia(a0),d0
		asr.l	#8,d0
		move.w	d0,obVelY(a0)
		rts
		
		
; ---------------------------------------------------------------------------
; Subroutine for Sonic to interact with	the floor after	jumping/falling
; ---------------------------------------------------------------------------

; ||||||||||||||| S U B	R O U T	I N E |||||||||||||||||||||||||||||||||||||||


GHZBall_Floor:
		move.w	obVelX(a0),d1
		move.w	obVelY(a0),d2
		jsr	(CalcAngle).l
		;move.b	d0,($FFFFFFEC).w ; unused i think
		subi.b	#$20,d0
		;move.b	d0,($FFFFFFED).w ; unused i think
		andi.b	#$C0,d0
		;move.b	d0,($FFFFFFEE).w ; unused i think
		cmpi.b	#$40,d0
		beq.w	GHZBall_HitLeftWall
		cmpi.b	#$80,d0
		beq.w	GHZBall_HitCeilingAndWalls
		cmpi.b	#$C0,d0
		beq.w	GHZBall_HitRightWall
		jsr	Sonic_HitWall ; this one is fine since its not actually sonic related
		tst.w	d1
		bpl.s	+
		sub.w	d1,obX(a0)
		move.w	#0,obVelX(a0)
+
		jsr	sub_14EB4 ; this one is fine since its not actually sonic related
		tst.w	d1
		bpl.s	+
		add.w	d1,obX(a0)
		move.w	#0,obVelX(a0)
+
		jsr	Sonic_HitFloor ; this one is fine since its also used for sidekick tails in s2
		;move.b	d1,($FFFFFFEF).w
		tst.w	d1
		bpl.s	locret_1367E2
		move.b	obVelY(a0),d2
		addq.b	#8,d2
		neg.b	d2
		cmp.b	d2,d1
		bge.s	+
		cmp.b	d2,d0
		blt.s	locret_1367E2
+
		add.w	d1,obY(a0)
		move.b	d3,obAngle(a0)
		jsr	GHZBall_ResetOnFloor ; Sonic_ResetOnFloor
		;move.b	#id_Walk,obAnim(a0) ; this isnt needed for the ball
		move.b	d3,d0
		addi.b	#$20,d0
		andi.b	#$40,d0
		bne.s	loc_1365C2
		move.b	d3,d0
		addi.b	#$10,d0
		andi.b	#$20,d0
		beq.s	loc_1364E2
		asr	obVelY(a0)
		bra.s	loc_136702
; ===========================================================================

loc_1364E2:
		move.w	#0,obVelY(a0)
		move.w	obVelX(a0),obInertia(a0)
		rts	
; ===========================================================================

loc_1365C2:
		move.w	#0,obVelX(a0)
		cmpi.w	#$FC0,obVelY(a0)
		ble.s	loc_136702
		move.w	#$FC0,obVelY(a0)

loc_136702:
		move.w	obVelY(a0),obInertia(a0)
		tst.b	d3
		bpl.s	locret_1367E2
		neg.w	obInertia(a0)

locret_1367E2:
		rts	
; ===========================================================================

GHZBall_HitLeftWall:
		jsr	Sonic_HitWall ; this one is fine since its not actually sonic related
		tst.w	d1
		bpl.s	GHZBall_HitCeiling
		sub.w	d1,obX(a0)
		move.w	#0,obVelX(a0)
		move.w	obVelY(a0),obInertia(a0)
		rts	
; ===========================================================================

GHZBall_HitCeiling:
		jsr	Sonic_DontRunOnWalls ; this one is fine since its also used for sidekick tails in s2
		tst.w	d1
		bpl.s	GHZBall_HitFloor
		sub.w	d1,obY(a0)
		tst.w	obVelY(a0)
		bpl.s	locret_136B22
		move.w	#0,obVelY(a0)

locret_136B22:
		rts	
; ===========================================================================

GHZBall_HitFloor:
		tst.w	obVelY(a0)
		bmi.s	locret_136E02
		jsr	Sonic_HitFloor ; this one is fine since its also used for sidekick tails in s2
		tst.w	d1
		bpl.s	locret_136E02
		add.w	d1,obY(a0)
		move.b	d3,obAngle(a0)
		jsr	GHZBall_ResetOnFloor ; Sonic_ResetOnFloor ; this is an issue, GHZBall_ResetOnFloor ; Sonic_ResetOnFloor shouldnt be used for the ball!
		;move.b	#id_Walk,obAnim(a0) ; this isnt needed for the ball
		move.w	#0,obVelY(a0)
		move.w	obVelX(a0),obInertia(a0)

locret_136E02:
		rts	
; ===========================================================================

GHZBall_HitCeilingAndWalls:
		jsr	Sonic_HitWall ; this one is fine since its also used for sidekick tails in s2
		tst.w	d1
		bpl.s	+
		sub.w	d1,obX(a0)
		move.w	#0,obVelX(a0)
+
		jsr	sub_14EB4 ; this one is fine since its also used for sidekick tails in s2
		tst.w	d1
		bpl.s	+
		add.w	d1,obX(a0)
		move.w	#0,obVelX(a0)
+
		jsr	Sonic_DontRunOnWalls ; this one is fine since its also used for sidekick tails in s2
		tst.w	d1
		bpl.s	locret_1373C2
		sub.w	d1,obY(a0)
		move.b	d3,d0
		addi.b	#$20,d0
		andi.b	#$40,d0
		bne.s	loc_137262
		move.w	#0,obVelY(a0)
		rts	
; ===========================================================================

loc_137262:
		move.b	d3,obAngle(a0)
		jsr	GHZBall_ResetOnFloor ; Sonic_ResetOnFloor ; this is an issue, GHZBall_ResetOnFloor ; Sonic_ResetOnFloor shouldnt be used for the ball!
		move.w	obVelY(a0),obInertia(a0)
		tst.b	d3
		bpl.s	locret_1373C2
		neg.w	obInertia(a0)

locret_1373C2:
		rts	
; ===========================================================================

GHZBall_HitRightWall:
		jsr	sub_14EB4 ; this one is fine since its also used for sidekick tails in s2
		tst.w	d1
		bpl.s	loc_137582
		add.w	d1,obX(a0)
		move.w	#0,obVelX(a0)
		move.w	obVelY(a0),obInertia(a0)
		rts	
; ===========================================================================

loc_137582:
		jsr	Sonic_DontRunOnWalls ; this one is fine since its also used for sidekick tails in s2
		tst.w	d1
		bpl.s	loc_137722
		sub.w	d1,obY(a0)
		tst.w	obVelY(a0)
		bpl.s	locret_137702
		move.w	#0,obVelY(a0)

locret_137702:
		rts	
; ===========================================================================

loc_137722:
		tst.w	obVelY(a0)
		bmi.s	locret_1379E2
		jsr	Sonic_HitFloor ; this one is fine since its also used for sidekick tails in s2
		tst.w	d1
		bpl.s	locret_1379E2
		add.w	d1,obY(a0)
		move.b	d3,obAngle(a0)
		jsr	GHZBall_ResetOnFloor ; Sonic_ResetOnFloor ; this is an issue, GHZBall_ResetOnFloor ; Sonic_ResetOnFloor shouldnt be used for the ball!
		;move.b	#id_Walk,obAnim(a0) ; this isnt needed for the ball
		move.w	#0,obVelY(a0)
		move.w	obVelX(a0),obInertia(a0)

locret_1379E2:
		rts	
; End of function GHZBall_Floor

; ---------------------------------------------------------------------------

GHZBall_ResetOnFloor ; Sonic_ResetOnFloor:
		bclr	#5,obStatus(a0)
		bclr	#1,obStatus(a0)
		bclr	#4,obStatus(a0)
		btst	#2,obStatus(a0)
		beq.s	+
		bclr	#2,obStatus(a0)
		move.b	#$13,obHeight(a0)
		move.b	#9,obWidth(a0)
		;move.b	#id_Walk,obAnim(a0)
		subq.w	#5,obY(a0)
+
		move.w	#0,$3E(a0)
		move.b	#0,$3C(a0)
		rts