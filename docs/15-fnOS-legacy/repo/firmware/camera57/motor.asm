
motor.ref:     file format elf64-littleaarch64


Disassembly of section .text:

0000000000005000 <.text>:
    5000:	910003e0 	mov	x0, sp
    5004:	14000001 	b	5008 <__libc_init@plt-0x3bf8>
    5008:	d100c3ff 	sub	sp, sp, #0x30
    500c:	a9027bfd 	stp	x29, x30, [sp, #32]
    5010:	910083fd 	add	x29, sp, #0x20
    5014:	90000028 	adrp	x8, 9000 <vsnprintf@plt+0x100>
    5018:	91000108 	add	x8, x8, #0x0
    501c:	90000029 	adrp	x9, 9000 <vsnprintf@plt+0x100>
    5020:	91004129 	add	x9, x9, #0x10
    5024:	a900a7e8 	stp	x8, x9, [sp, #8]
    5028:	90000028 	adrp	x8, 9000 <vsnprintf@plt+0x100>
    502c:	9100a108 	add	x8, x8, #0x28
    5030:	f9000fe8 	str	x8, [sp, #24]
    5034:	90000022 	adrp	x2, 9000 <vsnprintf@plt+0x100>
    5038:	f9457c42 	ldr	x2, [x2, #2808]
    503c:	910023e3 	add	x3, sp, #0x8
    5040:	aa1f03e1 	mov	x1, xzr
    5044:	94000eef 	bl	8c00 <__libc_init@plt>
    5048:	d10203ff 	sub	sp, sp, #0x80
    504c:	a9057bfd 	stp	x29, x30, [sp, #80]
    5050:	f90033f5 	str	x21, [sp, #96]
    5054:	a9074ff4 	stp	x20, x19, [sp, #112]
    5058:	910143fd 	add	x29, sp, #0x50
    505c:	d53bd055 	mrs	x21, tpidr_el0
    5060:	f94016a8 	ldr	x8, [x21, #40]
    5064:	f81f83a8 	stur	x8, [x29, #-8]
    5068:	52800020 	mov	w0, #0x1                   	// #1
    506c:	52800021 	mov	w1, #0x1                   	// #1
    5070:	94000ee8 	bl	8c10 <_ZN7android8hardware22configureRpcThreadpoolEmb@plt>
    5074:	52800400 	mov	w0, #0x20                  	// #32
    5078:	94000eea 	bl	8c20 <_Znwm@plt>
    507c:	aa0003f3 	mov	x19, x0
    5080:	940004d4 	bl	63d0 <__libc_init@plt-0x2830>
    5084:	ca1303a8 	eor	x8, x29, x19
    5088:	f13ffd1f 	cmp	x8, #0xfff
    508c:	f81f03b3 	stur	x19, [x29, #-16]
    5090:	54000048 	b.hi	5098 <__libc_init@plt-0x3b68>  // b.pmore
    5094:	94000ee7 	bl	8c30 <_ZN7android23sp_report_stack_pointerEv@plt>
    5098:	f9400268 	ldr	x8, [x19]
    509c:	f85e8108 	ldur	x8, [x8, #-24]
    50a0:	8b080260 	add	x0, x19, x8
    50a4:	d10043a1 	sub	x1, x29, #0x10
    50a8:	94000ee6 	bl	8c40 <_ZNK7android7RefBase9incStrongEPKv@plt>
    50ac:	f85f03a0 	ldur	x0, [x29, #-16]
    50b0:	528001c8 	mov	w8, #0xe                   	// #14
    50b4:	a902ffff 	stp	xzr, xzr, [sp, #40]
    50b8:	528cac89 	mov	w9, #0x6564                	// #25956
    50bc:	72ac2cc9 	movk	w9, #0x6166, lsl #16
    50c0:	f9001fff 	str	xzr, [sp, #56]
    50c4:	528eac2a 	mov	w10, #0x7561                	// #30049
    50c8:	72ae8d8a 	movk	w10, #0x746c, lsl #16
    50cc:	3900a3e8 	strb	w8, [sp, #40]
    50d0:	b80293e9 	stur	w9, [sp, #41]
    50d4:	b9002fea 	str	w10, [sp, #44]
    50d8:	9100a3e1 	add	x1, sp, #0x28
    50dc:	94000edd 	bl	8c50 <_ZN7android8hardware8ipcamera4V1_023ICameraRotateController17registerAsServiceERKNSt3__112basic_stringIcNS4_11char_traitsIcEENS4_9allocatorIcEEEE@plt>
    50e0:	3940a3e8 	ldrb	w8, [sp, #40]
    50e4:	2a0003f3 	mov	w19, w0
    50e8:	36000068 	tbz	w8, #0, 50f4 <__libc_init@plt-0x3b0c>
    50ec:	f9401fe0 	ldr	x0, [sp, #56]
    50f0:	94000edc 	bl	8c60 <_ZdlPv@plt>
    50f4:	34000133 	cbz	w19, 5118 <__libc_init@plt-0x3ae8>
    50f8:	d0ffffe1 	adrp	x1, 3000 <__libc_init@plt-0x5c00>
    50fc:	912e0421 	add	x1, x1, #0xb81
    5100:	d0ffffe2 	adrp	x2, 3000 <__libc_init@plt-0x5c00>
    5104:	91379442 	add	x2, x2, #0xde5
    5108:	528000c0 	mov	w0, #0x6                   	// #6
    510c:	94000ed9 	bl	8c70 <__android_log_print@plt>
    5110:	52800033 	mov	w19, #0x1                   	// #1
    5114:	140000f6 	b	54ec <__libc_init@plt-0x3714>
    5118:	f90013ff 	str	xzr, [sp, #32]
    511c:	52800400 	mov	w0, #0x20                  	// #32
    5120:	94000ec0 	bl	8c20 <_Znwm@plt>
    5124:	aa0003f3 	mov	x19, x0
    5128:	940001b8 	bl	5808 <__libc_init@plt-0x33f8>
    512c:	ca1d0268 	eor	x8, x19, x29
    5130:	f13ffd1f 	cmp	x8, #0xfff
    5134:	f90013f3 	str	x19, [sp, #32]
    5138:	54000048 	b.hi	5140 <__libc_init@plt-0x3ac0>  // b.pmore
    513c:	94000ebd 	bl	8c30 <_ZN7android23sp_report_stack_pointerEv@plt>
    5140:	f9400268 	ldr	x8, [x19]
    5144:	f85e8108 	ldur	x8, [x8, #-24]
    5148:	8b080260 	add	x0, x19, x8
    514c:	910083e1 	add	x1, sp, #0x20
    5150:	94000ebc 	bl	8c40 <_ZNK7android7RefBase9incStrongEPKv@plt>
    5154:	f94013e0 	ldr	x0, [sp, #32]
    5158:	528001c8 	mov	w8, #0xe                   	// #14
    515c:	a902ffff 	stp	xzr, xzr, [sp, #40]
    5160:	528cac89 	mov	w9, #0x6564                	// #25956
    5164:	72ac2cc9 	movk	w9, #0x6166, lsl #16
    5168:	f9001fff 	str	xzr, [sp, #56]
    516c:	528eac2a 	mov	w10, #0x7561                	// #30049
    5170:	72ae8d8a 	movk	w10, #0x746c, lsl #16
    5174:	3900a3e8 	strb	w8, [sp, #40]
    5178:	b80293e9 	stur	w9, [sp, #41]
    517c:	b9002fea 	str	w10, [sp, #44]
    5180:	9100a3e1 	add	x1, sp, #0x28
    5184:	94000ebf 	bl	8c80 <_ZN7android8hardware8ipcamera4V1_023ICameraScenesController17registerAsServiceERKNSt3__112basic_stringIcNS4_11char_traitsIcEENS4_9allocatorIcEEEE@plt>
    5188:	3940a3e8 	ldrb	w8, [sp, #40]
    518c:	2a0003f3 	mov	w19, w0
    5190:	36000068 	tbz	w8, #0, 519c <__libc_init@plt-0x3a64>
    5194:	f9401fe0 	ldr	x0, [sp, #56]
    5198:	94000eb2 	bl	8c60 <_ZdlPv@plt>
    519c:	34000133 	cbz	w19, 51c0 <__libc_init@plt-0x3a40>
    51a0:	d0ffffe1 	adrp	x1, 3000 <__libc_init@plt-0x5c00>
    51a4:	912e0421 	add	x1, x1, #0xb81
    51a8:	d0ffffe2 	adrp	x2, 3000 <__libc_init@plt-0x5c00>
    51ac:	911d1842 	add	x2, x2, #0x746
    51b0:	528000c0 	mov	w0, #0x6                   	// #6
    51b4:	94000eaf 	bl	8c70 <__android_log_print@plt>
    51b8:	52800033 	mov	w19, #0x1                   	// #1
    51bc:	140000c5 	b	54d0 <__libc_init@plt-0x3730>
    51c0:	f9000fff 	str	xzr, [sp, #24]
    51c4:	52800300 	mov	w0, #0x18                  	// #24
    51c8:	94000e96 	bl	8c20 <_Znwm@plt>
    51cc:	aa0003f3 	mov	x19, x0
    51d0:	94000124 	bl	5660 <__libc_init@plt-0x35a0>
    51d4:	ca1d0268 	eor	x8, x19, x29
    51d8:	f13ffd1f 	cmp	x8, #0xfff
    51dc:	f9000ff3 	str	x19, [sp, #24]
    51e0:	54000048 	b.hi	51e8 <__libc_init@plt-0x3a18>  // b.pmore
    51e4:	94000e93 	bl	8c30 <_ZN7android23sp_report_stack_pointerEv@plt>
    51e8:	f9400268 	ldr	x8, [x19]
    51ec:	f85e8108 	ldur	x8, [x8, #-24]
    51f0:	8b080260 	add	x0, x19, x8
    51f4:	910063e1 	add	x1, sp, #0x18
    51f8:	94000e92 	bl	8c40 <_ZNK7android7RefBase9incStrongEPKv@plt>
    51fc:	f9400fe0 	ldr	x0, [sp, #24]
    5200:	528001c8 	mov	w8, #0xe                   	// #14
    5204:	a902ffff 	stp	xzr, xzr, [sp, #40]
    5208:	528cac89 	mov	w9, #0x6564                	// #25956
    520c:	72ac2cc9 	movk	w9, #0x6166, lsl #16
    5210:	f9001fff 	str	xzr, [sp, #56]
    5214:	528eac2a 	mov	w10, #0x7561                	// #30049
    5218:	72ae8d8a 	movk	w10, #0x746c, lsl #16
    521c:	3900a3e8 	strb	w8, [sp, #40]
    5220:	b80293e9 	stur	w9, [sp, #41]
    5224:	b9002fea 	str	w10, [sp, #44]
    5228:	9100a3e1 	add	x1, sp, #0x28
    522c:	94000e99 	bl	8c90 <_ZN7android8hardware8ipcamera4V1_016IIrcutController17registerAsServiceERKNSt3__112basic_stringIcNS4_11char_traitsIcEENS4_9allocatorIcEEEE@plt>
    5230:	3940a3e8 	ldrb	w8, [sp, #40]
    5234:	2a0003f3 	mov	w19, w0
    5238:	36000068 	tbz	w8, #0, 5244 <__libc_init@plt-0x39bc>
    523c:	f9401fe0 	ldr	x0, [sp, #56]
    5240:	94000e88 	bl	8c60 <_ZdlPv@plt>
    5244:	34000133 	cbz	w19, 5268 <__libc_init@plt-0x3998>
    5248:	d0ffffe1 	adrp	x1, 3000 <__libc_init@plt-0x5c00>
    524c:	912e0421 	add	x1, x1, #0xb81
    5250:	d0ffffe2 	adrp	x2, 3000 <__libc_init@plt-0x5c00>
    5254:	912a6442 	add	x2, x2, #0xa99
    5258:	528000c0 	mov	w0, #0x6                   	// #6
    525c:	94000e85 	bl	8c70 <__android_log_print@plt>
    5260:	52800033 	mov	w19, #0x1                   	// #1
    5264:	14000094 	b	54b4 <__libc_init@plt-0x374c>
    5268:	f9000bff 	str	xzr, [sp, #16]
    526c:	52800300 	mov	w0, #0x18                  	// #24
    5270:	94000e6c 	bl	8c20 <_Znwm@plt>
    5274:	aa0003f3 	mov	x19, x0
    5278:	aa0003f4 	mov	x20, x0
    527c:	f8008e9f 	str	xzr, [x20, #8]!
    5280:	f900001f 	str	xzr, [x0]
    5284:	f900081f 	str	xzr, [x0, #16]
    5288:	aa1403e0 	mov	x0, x20
    528c:	94000e85 	bl	8ca0 <_ZN7android7RefBaseC2Ev@plt>
    5290:	90000028 	adrp	x8, 9000 <vsnprintf@plt+0x100>
    5294:	f9458108 	ldr	x8, [x8, #2816]
    5298:	a940a50a 	ldp	x10, x9, [x8, #8]
    529c:	f9000269 	str	x9, [x19]
    52a0:	f85e8129 	ldur	x9, [x9, #-24]
    52a4:	a941b10b 	ldp	x11, x12, [x8, #24]
    52a8:	f8296a6b 	str	x11, [x19, x9]
    52ac:	90000029 	adrp	x9, 9000 <vsnprintf@plt+0x100>
    52b0:	f9458529 	ldr	x9, [x9, #2824]
    52b4:	f900026a 	str	x10, [x19]
    52b8:	f85e814a 	ldur	x10, [x10, #-24]
    52bc:	91006128 	add	x8, x9, #0x18
    52c0:	91032129 	add	x9, x9, #0xc8
    52c4:	f82a6a6c 	str	x12, [x19, x10]
    52c8:	ca1d026a 	eor	x10, x19, x29
    52cc:	f9000268 	str	x8, [x19]
    52d0:	f13ffd5f 	cmp	x10, #0xfff
    52d4:	f9000289 	str	x9, [x20]
    52d8:	f9000bf3 	str	x19, [sp, #16]
    52dc:	54000068 	b.hi	52e8 <__libc_init@plt-0x3918>  // b.pmore
    52e0:	94000e54 	bl	8c30 <_ZN7android23sp_report_stack_pointerEv@plt>
    52e4:	f9400268 	ldr	x8, [x19]
    52e8:	f85e8108 	ldur	x8, [x8, #-24]
    52ec:	8b080260 	add	x0, x19, x8
    52f0:	910043e1 	add	x1, sp, #0x10
    52f4:	94000e53 	bl	8c40 <_ZNK7android7RefBase9incStrongEPKv@plt>
    52f8:	f9400be0 	ldr	x0, [sp, #16]
    52fc:	528001c8 	mov	w8, #0xe                   	// #14
    5300:	a902ffff 	stp	xzr, xzr, [sp, #40]
    5304:	528cac89 	mov	w9, #0x6564                	// #25956
    5308:	72ac2cc9 	movk	w9, #0x6166, lsl #16
    530c:	f9001fff 	str	xzr, [sp, #56]
    5310:	528eac2a 	mov	w10, #0x7561                	// #30049
    5314:	72ae8d8a 	movk	w10, #0x746c, lsl #16
    5318:	3900a3e8 	strb	w8, [sp, #40]
    531c:	b80293e9 	stur	w9, [sp, #41]
    5320:	b9002fea 	str	w10, [sp, #44]
    5324:	9100a3e1 	add	x1, sp, #0x28
    5328:	94000e62 	bl	8cb0 <_ZN7android8hardware8ipcamera4V1_014ILedController17registerAsServiceERKNSt3__112basic_stringIcNS4_11char_traitsIcEENS4_9allocatorIcEEEE@plt>
    532c:	3940a3e8 	ldrb	w8, [sp, #40]
    5330:	2a0003f3 	mov	w19, w0
    5334:	36000068 	tbz	w8, #0, 5340 <__libc_init@plt-0x38c0>
    5338:	f9401fe0 	ldr	x0, [sp, #56]
    533c:	94000e49 	bl	8c60 <_ZdlPv@plt>
    5340:	34000133 	cbz	w19, 5364 <__libc_init@plt-0x389c>
    5344:	d0ffffe1 	adrp	x1, 3000 <__libc_init@plt-0x5c00>
    5348:	912e0421 	add	x1, x1, #0xb81
    534c:	d0ffffe2 	adrp	x2, 3000 <__libc_init@plt-0x5c00>
    5350:	911dc842 	add	x2, x2, #0x772
    5354:	528000c0 	mov	w0, #0x6                   	// #6
    5358:	94000e46 	bl	8c70 <__android_log_print@plt>
    535c:	52800033 	mov	w19, #0x1                   	// #1
    5360:	1400004e 	b	5498 <__libc_init@plt-0x3768>
    5364:	f90007ff 	str	xzr, [sp, #8]
    5368:	52800300 	mov	w0, #0x18                  	// #24
    536c:	94000e2d 	bl	8c20 <_Znwm@plt>
    5370:	aa0003f3 	mov	x19, x0
    5374:	aa0003f4 	mov	x20, x0
    5378:	f8008e9f 	str	xzr, [x20, #8]!
    537c:	f900001f 	str	xzr, [x0]
    5380:	f900081f 	str	xzr, [x0, #16]
    5384:	aa1403e0 	mov	x0, x20
    5388:	94000e46 	bl	8ca0 <_ZN7android7RefBaseC2Ev@plt>
    538c:	90000028 	adrp	x8, 9000 <vsnprintf@plt+0x100>
    5390:	f9458908 	ldr	x8, [x8, #2832]
    5394:	a940a50a 	ldp	x10, x9, [x8, #8]
    5398:	f9000269 	str	x9, [x19]
    539c:	f85e8129 	ldur	x9, [x9, #-24]
    53a0:	a941b10b 	ldp	x11, x12, [x8, #24]
    53a4:	f8296a6b 	str	x11, [x19, x9]
    53a8:	90000029 	adrp	x9, 9000 <vsnprintf@plt+0x100>
    53ac:	f9458d29 	ldr	x9, [x9, #2840]
    53b0:	f900026a 	str	x10, [x19]
    53b4:	f85e814a 	ldur	x10, [x10, #-24]
    53b8:	91006128 	add	x8, x9, #0x18
    53bc:	91030129 	add	x9, x9, #0xc0
    53c0:	f82a6a6c 	str	x12, [x19, x10]
    53c4:	ca1d026a 	eor	x10, x19, x29
    53c8:	f9000268 	str	x8, [x19]
    53cc:	f13ffd5f 	cmp	x10, #0xfff
    53d0:	f9000289 	str	x9, [x20]
    53d4:	f90007f3 	str	x19, [sp, #8]
    53d8:	54000068 	b.hi	53e4 <__libc_init@plt-0x381c>  // b.pmore
    53dc:	94000e15 	bl	8c30 <_ZN7android23sp_report_stack_pointerEv@plt>
    53e0:	f9400268 	ldr	x8, [x19]
    53e4:	f85e8108 	ldur	x8, [x8, #-24]
    53e8:	8b080260 	add	x0, x19, x8
    53ec:	910023e1 	add	x1, sp, #0x8
    53f0:	94000e14 	bl	8c40 <_ZNK7android7RefBase9incStrongEPKv@plt>
    53f4:	f94007e0 	ldr	x0, [sp, #8]
    53f8:	528001c8 	mov	w8, #0xe                   	// #14
    53fc:	a902ffff 	stp	xzr, xzr, [sp, #40]
    5400:	528cac89 	mov	w9, #0x6564                	// #25956
    5404:	72ac2cc9 	movk	w9, #0x6166, lsl #16
    5408:	f9001fff 	str	xzr, [sp, #56]
    540c:	528eac2a 	mov	w10, #0x7561                	// #30049
    5410:	72ae8d8a 	movk	w10, #0x746c, lsl #16
    5414:	3900a3e8 	strb	w8, [sp, #40]
    5418:	b80293e9 	stur	w9, [sp, #41]
    541c:	b9002fea 	str	w10, [sp, #44]
    5420:	9100a3e1 	add	x1, sp, #0x28
    5424:	94000e27 	bl	8cc0 <_ZN7android8hardware8ipcamera4V1_017ISensorController17registerAsServiceERKNSt3__112basic_stringIcNS4_11char_traitsIcEENS4_9allocatorIcEEEE@plt>
    5428:	3940a3e8 	ldrb	w8, [sp, #40]
    542c:	2a0003f3 	mov	w19, w0
    5430:	36000068 	tbz	w8, #0, 543c <__libc_init@plt-0x37c4>
    5434:	f9401fe0 	ldr	x0, [sp, #56]
    5438:	94000e0a 	bl	8c60 <_ZdlPv@plt>
    543c:	34000133 	cbz	w19, 5460 <__libc_init@plt-0x37a0>
    5440:	d0ffffe1 	adrp	x1, 3000 <__libc_init@plt-0x5c00>
    5444:	912e0421 	add	x1, x1, #0xb81
    5448:	d0ffffe2 	adrp	x2, 3000 <__libc_init@plt-0x5c00>
    544c:	91276842 	add	x2, x2, #0x9da
    5450:	528000c0 	mov	w0, #0x6                   	// #6
    5454:	94000e07 	bl	8c70 <__android_log_print@plt>
    5458:	52800033 	mov	w19, #0x1                   	// #1
    545c:	14000008 	b	547c <__libc_init@plt-0x3784>
    5460:	94000e1c 	bl	8cd0 <_ZN7android8hardware17joinRpcThreadpoolEv@plt>
    5464:	d0ffffe1 	adrp	x1, 3000 <__libc_init@plt-0x5c00>
    5468:	912e0421 	add	x1, x1, #0xb81
    546c:	d0ffffe2 	adrp	x2, 3000 <__libc_init@plt-0x5c00>
    5470:	91214442 	add	x2, x2, #0x851
    5474:	52800080 	mov	w0, #0x4                   	// #4
    5478:	94000dfe 	bl	8c70 <__android_log_print@plt>
    547c:	f94007e8 	ldr	x8, [sp, #8]
    5480:	b40000c8 	cbz	x8, 5498 <__libc_init@plt-0x3768>
    5484:	f9400109 	ldr	x9, [x8]
    5488:	f85e8129 	ldur	x9, [x9, #-24]
    548c:	8b090100 	add	x0, x8, x9
    5490:	910023e1 	add	x1, sp, #0x8
    5494:	94000e13 	bl	8ce0 <_ZNK7android7RefBase9decStrongEPKv@plt>
    5498:	f9400be8 	ldr	x8, [sp, #16]
    549c:	b40000c8 	cbz	x8, 54b4 <__libc_init@plt-0x374c>
    54a0:	f9400109 	ldr	x9, [x8]
    54a4:	f85e8129 	ldur	x9, [x9, #-24]
    54a8:	8b090100 	add	x0, x8, x9
    54ac:	910043e1 	add	x1, sp, #0x10
    54b0:	94000e0c 	bl	8ce0 <_ZNK7android7RefBase9decStrongEPKv@plt>
    54b4:	f9400fe8 	ldr	x8, [sp, #24]
    54b8:	b40000c8 	cbz	x8, 54d0 <__libc_init@plt-0x3730>
    54bc:	f9400109 	ldr	x9, [x8]
    54c0:	f85e8129 	ldur	x9, [x9, #-24]
    54c4:	8b090100 	add	x0, x8, x9
    54c8:	910063e1 	add	x1, sp, #0x18
    54cc:	94000e05 	bl	8ce0 <_ZNK7android7RefBase9decStrongEPKv@plt>
    54d0:	f94013e8 	ldr	x8, [sp, #32]
    54d4:	b40000c8 	cbz	x8, 54ec <__libc_init@plt-0x3714>
    54d8:	f9400109 	ldr	x9, [x8]
    54dc:	f85e8129 	ldur	x9, [x9, #-24]
    54e0:	8b090100 	add	x0, x8, x9
    54e4:	910083e1 	add	x1, sp, #0x20
    54e8:	94000dfe 	bl	8ce0 <_ZNK7android7RefBase9decStrongEPKv@plt>
    54ec:	f85f03a8 	ldur	x8, [x29, #-16]
    54f0:	b40000c8 	cbz	x8, 5508 <__libc_init@plt-0x36f8>
    54f4:	f9400109 	ldr	x9, [x8]
    54f8:	f85e8129 	ldur	x9, [x9, #-24]
    54fc:	8b090100 	add	x0, x8, x9
    5500:	d10043a1 	sub	x1, x29, #0x10
    5504:	94000df7 	bl	8ce0 <_ZNK7android7RefBase9decStrongEPKv@plt>
    5508:	f94016a8 	ldr	x8, [x21, #40]
    550c:	f85f83a9 	ldur	x9, [x29, #-8]
    5510:	eb09011f 	cmp	x8, x9
    5514:	540000e1 	b.ne	5530 <__libc_init@plt-0x36d0>  // b.any
    5518:	2a1303e0 	mov	w0, w19
    551c:	a9474ff4 	ldp	x20, x19, [sp, #112]
    5520:	f94033f5 	ldr	x21, [sp, #96]
    5524:	a9457bfd 	ldp	x29, x30, [sp, #80]
    5528:	910203ff 	add	sp, sp, #0x80
    552c:	d65f03c0 	ret
    5530:	94000df0 	bl	8cf0 <__stack_chk_fail@plt>
    5534:	2a1f03e0 	mov	w0, wzr
    5538:	d65f03c0 	ret
    553c:	91002000 	add	x0, x0, #0x8
    5540:	14000df0 	b	8d00 <_ZN7android7RefBaseD2Ev@plt>
    5544:	a9be7bfd 	stp	x29, x30, [sp, #-32]!
    5548:	f9000bf3 	str	x19, [sp, #16]
    554c:	910003fd 	mov	x29, sp
    5550:	aa0003f3 	mov	x19, x0
    5554:	91002000 	add	x0, x0, #0x8
    5558:	94000dea 	bl	8d00 <_ZN7android7RefBaseD2Ev@plt>
    555c:	aa1303e0 	mov	x0, x19
    5560:	f9400bf3 	ldr	x19, [sp, #16]
    5564:	a8c27bfd 	ldp	x29, x30, [sp], #32
    5568:	14000dbe 	b	8c60 <_ZdlPv@plt>
    556c:	f9400008 	ldr	x8, [x0]
    5570:	f85e8108 	ldur	x8, [x8, #-24]
    5574:	8b080008 	add	x8, x0, x8
    5578:	91002100 	add	x0, x8, #0x8
    557c:	14000de1 	b	8d00 <_ZN7android7RefBaseD2Ev@plt>
    5580:	a9be7bfd 	stp	x29, x30, [sp, #-32]!
    5584:	f9000bf3 	str	x19, [sp, #16]
    5588:	910003fd 	mov	x29, sp
    558c:	f9400008 	ldr	x8, [x0]
    5590:	f85e8108 	ldur	x8, [x8, #-24]
    5594:	8b080013 	add	x19, x0, x8
    5598:	91002260 	add	x0, x19, #0x8
    559c:	94000dd9 	bl	8d00 <_ZN7android7RefBaseD2Ev@plt>
    55a0:	aa1303e0 	mov	x0, x19
    55a4:	f9400bf3 	ldr	x19, [sp, #16]
    55a8:	a8c27bfd 	ldp	x29, x30, [sp], #32
    55ac:	14000dad 	b	8c60 <_ZdlPv@plt>
    55b0:	a9be7bfd 	stp	x29, x30, [sp, #-32]!
    55b4:	f9000bf3 	str	x19, [sp, #16]
    55b8:	910003fd 	mov	x29, sp
    55bc:	aa0803f3 	mov	x19, x8
    55c0:	94000cd8 	bl	8920 <__libc_init@plt-0x2e0>
    55c4:	6f00e400 	movi	v0.2d, #0x0
    55c8:	3900827f 	strb	wzr, [x19, #32]
    55cc:	ad000260 	stp	q0, q0, [x19]
    55d0:	b9002660 	str	w0, [x19, #36]
    55d4:	f9400bf3 	ldr	x19, [sp, #16]
    55d8:	a8c27bfd 	ldp	x29, x30, [sp], #32
    55dc:	d65f03c0 	ret
    55e0:	a9be7bfd 	stp	x29, x30, [sp, #-32]!
    55e4:	f9000bf3 	str	x19, [sp, #16]
    55e8:	910003fd 	mov	x29, sp
    55ec:	aa0803f3 	mov	x19, x8
    55f0:	7103fc3f 	cmp	w1, #0xff
    55f4:	54000069 	b.ls	5600 <__libc_init@plt-0x3600>  // b.plast
    55f8:	128002a8 	mov	w8, #0xffffffea            	// #-22
    55fc:	14000005 	b	5610 <__libc_init@plt-0x35f0>
    5600:	2a0103e0 	mov	w0, w1
    5604:	94000c77 	bl	87e0 <__libc_init@plt-0x420>
    5608:	128004a8 	mov	w8, #0xffffffda            	// #-38
    560c:	0a807d08 	and	w8, w8, w0, asr #31
    5610:	6f00e400 	movi	v0.2d, #0x0
    5614:	3900827f 	strb	wzr, [x19, #32]
    5618:	ad000260 	stp	q0, q0, [x19]
    561c:	b9002668 	str	w8, [x19, #36]
    5620:	f9400bf3 	ldr	x19, [sp, #16]
    5624:	a8c27bfd 	ldp	x29, x30, [sp], #32
    5628:	d65f03c0 	ret
    562c:	d4200020 	brk	#0x1
    5630:	a9be7bfd 	stp	x29, x30, [sp, #-32]!
    5634:	f9000bf3 	str	x19, [sp, #16]
    5638:	910003fd 	mov	x29, sp
    563c:	aa0803f3 	mov	x19, x8
    5640:	94000d24 	bl	8ad0 <__libc_init@plt-0x130>
    5644:	6f00e400 	movi	v0.2d, #0x0
    5648:	3900827f 	strb	wzr, [x19, #32]
    564c:	ad000260 	stp	q0, q0, [x19]
    5650:	b9002660 	str	w0, [x19, #36]
    5654:	f9400bf3 	ldr	x19, [sp, #16]
    5658:	a8c27bfd 	ldp	x29, x30, [sp], #32
    565c:	d65f03c0 	ret
    5660:	a9be7bfd 	stp	x29, x30, [sp, #-32]!
    5664:	f9000bf3 	str	x19, [sp, #16]
    5668:	910003fd 	mov	x29, sp
    566c:	aa0003f3 	mov	x19, x0
    5670:	91002000 	add	x0, x0, #0x8
    5674:	94000d8b 	bl	8ca0 <_ZN7android7RefBaseC2Ev@plt>
    5678:	90000028 	adrp	x8, 9000 <vsnprintf@plt+0x100>
    567c:	9115a108 	add	x8, x8, #0x568
    5680:	9102a109 	add	x9, x8, #0xa8
    5684:	a9002668 	stp	x8, x9, [x19]
    5688:	f9400bf3 	ldr	x19, [sp, #16]
    568c:	a8c27bfd 	ldp	x29, x30, [sp], #32
    5690:	14000831 	b	7754 <__libc_init@plt-0x14ac>
    5694:	a9be7bfd 	stp	x29, x30, [sp, #-32]!
    5698:	f9000bf3 	str	x19, [sp, #16]
    569c:	910003fd 	mov	x29, sp
    56a0:	aa0003f3 	mov	x19, x0
    56a4:	90000028 	adrp	x8, 9000 <vsnprintf@plt+0x100>
    56a8:	9115a108 	add	x8, x8, #0x568
    56ac:	9102a109 	add	x9, x8, #0xa8
    56b0:	f9000008 	str	x8, [x0]
    56b4:	f8008e69 	str	x9, [x19, #8]!
    56b8:	9400086c 	bl	7868 <__libc_init@plt-0x1398>
    56bc:	aa1303e0 	mov	x0, x19
    56c0:	f9400bf3 	ldr	x19, [sp, #16]
    56c4:	a8c27bfd 	ldp	x29, x30, [sp], #32
    56c8:	14000d8e 	b	8d00 <_ZN7android7RefBaseD2Ev@plt>
    56cc:	a9be7bfd 	stp	x29, x30, [sp, #-32]!
    56d0:	f9000bf3 	str	x19, [sp, #16]
    56d4:	910003fd 	mov	x29, sp
    56d8:	90000028 	adrp	x8, 9000 <vsnprintf@plt+0x100>
    56dc:	9115a108 	add	x8, x8, #0x568
    56e0:	9102a109 	add	x9, x8, #0xa8
    56e4:	f940000a 	ldr	x10, [x0]
    56e8:	f85e814a 	ldur	x10, [x10, #-24]
    56ec:	8b0a0013 	add	x19, x0, x10
    56f0:	f82a6808 	str	x8, [x0, x10]
    56f4:	f8008e69 	str	x9, [x19, #8]!
    56f8:	9400085c 	bl	7868 <__libc_init@plt-0x1398>
    56fc:	aa1303e0 	mov	x0, x19
    5700:	f9400bf3 	ldr	x19, [sp, #16]
    5704:	a8c27bfd 	ldp	x29, x30, [sp], #32
    5708:	14000d7e 	b	8d00 <_ZN7android7RefBaseD2Ev@plt>
    570c:	a9be7bfd 	stp	x29, x30, [sp, #-32]!
    5710:	a9014ff4 	stp	x20, x19, [sp, #16]
    5714:	910003fd 	mov	x29, sp
    5718:	aa0003f3 	mov	x19, x0
    571c:	90000028 	adrp	x8, 9000 <vsnprintf@plt+0x100>
    5720:	9115a108 	add	x8, x8, #0x568
    5724:	9102a109 	add	x9, x8, #0xa8
    5728:	aa0003f4 	mov	x20, x0
    572c:	f9000008 	str	x8, [x0]
    5730:	f8008e89 	str	x9, [x20, #8]!
    5734:	9400084d 	bl	7868 <__libc_init@plt-0x1398>
    5738:	aa1403e0 	mov	x0, x20
    573c:	94000d71 	bl	8d00 <_ZN7android7RefBaseD2Ev@plt>
    5740:	aa1303e0 	mov	x0, x19
    5744:	a9414ff4 	ldp	x20, x19, [sp, #16]
    5748:	a8c27bfd 	ldp	x29, x30, [sp], #32
    574c:	14000d45 	b	8c60 <_ZdlPv@plt>
    5750:	a9be7bfd 	stp	x29, x30, [sp, #-32]!
    5754:	a9014ff4 	stp	x20, x19, [sp, #16]
    5758:	910003fd 	mov	x29, sp
    575c:	90000028 	adrp	x8, 9000 <vsnprintf@plt+0x100>
    5760:	9115a108 	add	x8, x8, #0x568
    5764:	9102a109 	add	x9, x8, #0xa8
    5768:	f940000a 	ldr	x10, [x0]
    576c:	f85e814a 	ldur	x10, [x10, #-24]
    5770:	8b0a0013 	add	x19, x0, x10
    5774:	aa1303f4 	mov	x20, x19
    5778:	f9000268 	str	x8, [x19]
    577c:	f8008e89 	str	x9, [x20, #8]!
    5780:	9400083a 	bl	7868 <__libc_init@plt-0x1398>
    5784:	aa1403e0 	mov	x0, x20
    5788:	94000d5e 	bl	8d00 <_ZN7android7RefBaseD2Ev@plt>
    578c:	aa1303e0 	mov	x0, x19
    5790:	a9414ff4 	ldp	x20, x19, [sp, #16]
    5794:	a8c27bfd 	ldp	x29, x30, [sp], #32
    5798:	14000d32 	b	8c60 <_ZdlPv@plt>
    579c:	a9be7bfd 	stp	x29, x30, [sp, #-32]!
    57a0:	f9000bf3 	str	x19, [sp, #16]
    57a4:	910003fd 	mov	x29, sp
    57a8:	aa0803f3 	mov	x19, x8
    57ac:	12001c28 	and	w8, w1, #0xff
    57b0:	7100051f 	cmp	w8, #0x1
    57b4:	54000080 	b.eq	57c4 <__libc_init@plt-0x343c>  // b.none
    57b8:	35000188 	cbnz	w8, 57e8 <__libc_init@plt-0x3418>
    57bc:	52800060 	mov	w0, #0x3                   	// #3
    57c0:	14000002 	b	57c8 <__libc_init@plt-0x3438>
    57c4:	52800040 	mov	w0, #0x2                   	// #2
    57c8:	94000a55 	bl	811c <__libc_init@plt-0xae4>
    57cc:	5281a800 	mov	w0, #0xd40                 	// #3392
    57d0:	72a00060 	movk	w0, #0x3, lsl #16
    57d4:	94000d4f 	bl	8d10 <usleep@plt>
    57d8:	52800020 	mov	w0, #0x1                   	// #1
    57dc:	94000a50 	bl	811c <__libc_init@plt-0xae4>
    57e0:	2a1f03e8 	mov	w8, wzr
    57e4:	14000002 	b	57ec <__libc_init@plt-0x3414>
    57e8:	128004a8 	mov	w8, #0xffffffda            	// #-38
    57ec:	6f00e400 	movi	v0.2d, #0x0
    57f0:	3900827f 	strb	wzr, [x19, #32]
    57f4:	ad000260 	stp	q0, q0, [x19]
    57f8:	b9002668 	str	w8, [x19, #36]
    57fc:	f9400bf3 	ldr	x19, [sp, #16]
    5800:	a8c27bfd 	ldp	x29, x30, [sp], #32
    5804:	d65f03c0 	ret
    5808:	a9be7bfd 	stp	x29, x30, [sp, #-32]!
    580c:	f9000bf3 	str	x19, [sp, #16]
    5810:	910003fd 	mov	x29, sp
    5814:	aa0003f3 	mov	x19, x0
    5818:	91004000 	add	x0, x0, #0x10
    581c:	94000d21 	bl	8ca0 <_ZN7android7RefBaseC2Ev@plt>
    5820:	90000028 	adrp	x8, 9000 <vsnprintf@plt+0x100>
    5824:	91196108 	add	x8, x8, #0x658
    5828:	9102c109 	add	x9, x8, #0xb0
    582c:	5280006a 	mov	w10, #0x3                   	// #3
    5830:	f9000268 	str	x8, [x19]
    5834:	f9000a69 	str	x9, [x19, #16]
    5838:	3900226a 	strb	w10, [x19, #8]
    583c:	d0ffffe1 	adrp	x1, 3000 <__libc_init@plt-0x5c00>
    5840:	912e0421 	add	x1, x1, #0xb81
    5844:	d0ffffe2 	adrp	x2, 3000 <__libc_init@plt-0x5c00>
    5848:	9131d042 	add	x2, x2, #0xc74
    584c:	d0ffffe3 	adrp	x3, 3000 <__libc_init@plt-0x5c00>
    5850:	91290863 	add	x3, x3, #0xa42
    5854:	52800080 	mov	w0, #0x4                   	// #4
    5858:	94000d06 	bl	8c70 <__android_log_print@plt>
    585c:	2a1f03e0 	mov	w0, wzr
    5860:	94000be0 	bl	87e0 <__libc_init@plt-0x420>
    5864:	52800060 	mov	w0, #0x3                   	// #3
    5868:	94000a2d 	bl	811c <__libc_init@plt-0xae4>
    586c:	5281a800 	mov	w0, #0xd40                 	// #3392
    5870:	72a00060 	movk	w0, #0x3, lsl #16
    5874:	94000d27 	bl	8d10 <usleep@plt>
    5878:	52800020 	mov	w0, #0x1                   	// #1
    587c:	94000a28 	bl	811c <__libc_init@plt-0xae4>
    5880:	d0ffffe0 	adrp	x0, 3000 <__libc_init@plt-0x5c00>
    5884:	91341800 	add	x0, x0, #0xd06
    5888:	d0ffffe1 	adrp	x1, 3000 <__libc_init@plt-0x5c00>
    588c:	912e9c21 	add	x1, x1, #0xba7
    5890:	f9400bf3 	ldr	x19, [sp, #16]
    5894:	a8c27bfd 	ldp	x29, x30, [sp], #32
    5898:	14000d22 	b	8d20 <property_set@plt>
    589c:	a9be7bfd 	stp	x29, x30, [sp, #-32]!
    58a0:	f9000bf3 	str	x19, [sp, #16]
    58a4:	910003fd 	mov	x29, sp
    58a8:	aa0003f3 	mov	x19, x0
    58ac:	90000028 	adrp	x8, 9000 <vsnprintf@plt+0x100>
    58b0:	91196108 	add	x8, x8, #0x658
    58b4:	9102c109 	add	x9, x8, #0xb0
    58b8:	f9000008 	str	x8, [x0]
    58bc:	f8010e69 	str	x9, [x19, #16]!
    58c0:	b0000020 	adrp	x0, a000 <vsnprintf@plt+0x1100>
    58c4:	91334000 	add	x0, x0, #0xcd0
    58c8:	94000d1a 	bl	8d30 <pthread_mutex_destroy@plt>
    58cc:	aa1303e0 	mov	x0, x19
    58d0:	f9400bf3 	ldr	x19, [sp, #16]
    58d4:	a8c27bfd 	ldp	x29, x30, [sp], #32
    58d8:	14000d0a 	b	8d00 <_ZN7android7RefBaseD2Ev@plt>
    58dc:	a9be7bfd 	stp	x29, x30, [sp, #-32]!
    58e0:	f9000bf3 	str	x19, [sp, #16]
    58e4:	910003fd 	mov	x29, sp
    58e8:	90000028 	adrp	x8, 9000 <vsnprintf@plt+0x100>
    58ec:	91196108 	add	x8, x8, #0x658
    58f0:	9102c109 	add	x9, x8, #0xb0
    58f4:	f940000a 	ldr	x10, [x0]
    58f8:	f85e814a 	ldur	x10, [x10, #-24]
    58fc:	8b0a0013 	add	x19, x0, x10
    5900:	f82a6808 	str	x8, [x0, x10]
    5904:	f8010e69 	str	x9, [x19, #16]!
    5908:	b0000020 	adrp	x0, a000 <vsnprintf@plt+0x1100>
    590c:	91334000 	add	x0, x0, #0xcd0
    5910:	94000d08 	bl	8d30 <pthread_mutex_destroy@plt>
    5914:	aa1303e0 	mov	x0, x19
    5918:	f9400bf3 	ldr	x19, [sp, #16]
    591c:	a8c27bfd 	ldp	x29, x30, [sp], #32
    5920:	14000cf8 	b	8d00 <_ZN7android7RefBaseD2Ev@plt>
    5924:	a9be7bfd 	stp	x29, x30, [sp, #-32]!
    5928:	a9014ff4 	stp	x20, x19, [sp, #16]
    592c:	910003fd 	mov	x29, sp
    5930:	aa0003f3 	mov	x19, x0
    5934:	90000028 	adrp	x8, 9000 <vsnprintf@plt+0x100>
    5938:	91196108 	add	x8, x8, #0x658
    593c:	9102c109 	add	x9, x8, #0xb0
    5940:	aa0003f4 	mov	x20, x0
    5944:	f9000008 	str	x8, [x0]
    5948:	f8010e89 	str	x9, [x20, #16]!
    594c:	b0000020 	adrp	x0, a000 <vsnprintf@plt+0x1100>
    5950:	91334000 	add	x0, x0, #0xcd0
    5954:	94000cf7 	bl	8d30 <pthread_mutex_destroy@plt>
    5958:	aa1403e0 	mov	x0, x20
    595c:	94000ce9 	bl	8d00 <_ZN7android7RefBaseD2Ev@plt>
    5960:	aa1303e0 	mov	x0, x19
    5964:	a9414ff4 	ldp	x20, x19, [sp, #16]
    5968:	a8c27bfd 	ldp	x29, x30, [sp], #32
    596c:	14000cbd 	b	8c60 <_ZdlPv@plt>
    5970:	a9be7bfd 	stp	x29, x30, [sp, #-32]!
    5974:	a9014ff4 	stp	x20, x19, [sp, #16]
    5978:	910003fd 	mov	x29, sp
    597c:	90000028 	adrp	x8, 9000 <vsnprintf@plt+0x100>
    5980:	91196108 	add	x8, x8, #0x658
    5984:	9102c109 	add	x9, x8, #0xb0
    5988:	f940000a 	ldr	x10, [x0]
    598c:	f85e814a 	ldur	x10, [x10, #-24]
    5990:	8b0a0013 	add	x19, x0, x10
    5994:	aa1303f4 	mov	x20, x19
    5998:	f9000268 	str	x8, [x19]
    599c:	f8010e89 	str	x9, [x20, #16]!
    59a0:	b0000020 	adrp	x0, a000 <vsnprintf@plt+0x1100>
    59a4:	91334000 	add	x0, x0, #0xcd0
    59a8:	94000ce2 	bl	8d30 <pthread_mutex_destroy@plt>
    59ac:	aa1403e0 	mov	x0, x20
    59b0:	94000cd4 	bl	8d00 <_ZN7android7RefBaseD2Ev@plt>
    59b4:	aa1303e0 	mov	x0, x19
    59b8:	a9414ff4 	ldp	x20, x19, [sp, #16]
    59bc:	a8c27bfd 	ldp	x29, x30, [sp], #32
    59c0:	14000ca8 	b	8c60 <_ZdlPv@plt>
    59c4:	a9bd7bfd 	stp	x29, x30, [sp, #-48]!
    59c8:	a90157f6 	stp	x22, x21, [sp, #16]
    59cc:	a9024ff4 	stp	x20, x19, [sp, #32]
    59d0:	910003fd 	mov	x29, sp
    59d4:	2a0103f4 	mov	w20, w1
    59d8:	aa0803f3 	mov	x19, x8
    59dc:	12001c28 	and	w8, w1, #0xff
    59e0:	71000d1f 	cmp	w8, #0x3
    59e4:	54000183 	b.cc	5a14 <__libc_init@plt-0x31ec>  // b.lo, b.ul, b.last
    59e8:	d0ffffe1 	adrp	x1, 3000 <__libc_init@plt-0x5c00>
    59ec:	912e0421 	add	x1, x1, #0xb81
    59f0:	d0ffffe2 	adrp	x2, 3000 <__libc_init@plt-0x5c00>
    59f4:	91280042 	add	x2, x2, #0xa00
    59f8:	d0ffffe3 	adrp	x3, 3000 <__libc_init@plt-0x5c00>
    59fc:	91384463 	add	x3, x3, #0xe11
    5a00:	528000c0 	mov	w0, #0x6                   	// #6
    5a04:	2a1403e4 	mov	w4, w20
    5a08:	94000c9a 	bl	8c70 <__android_log_print@plt>
    5a0c:	128004a8 	mov	w8, #0xffffffda            	// #-38
    5a10:	14000037 	b	5aec <__libc_init@plt-0x3114>
    5a14:	aa0003f5 	mov	x21, x0
    5a18:	39402004 	ldrb	w4, [x0, #8]
    5a1c:	6b34009f 	cmp	w4, w20, uxtb
    5a20:	54000640 	b.eq	5ae8 <__libc_init@plt-0x3118>  // b.none
    5a24:	d0ffffe1 	adrp	x1, 3000 <__libc_init@plt-0x5c00>
    5a28:	912e0421 	add	x1, x1, #0xb81
    5a2c:	d0ffffe2 	adrp	x2, 3000 <__libc_init@plt-0x5c00>
    5a30:	91296442 	add	x2, x2, #0xa59
    5a34:	d0ffffe3 	adrp	x3, 3000 <__libc_init@plt-0x5c00>
    5a38:	91384463 	add	x3, x3, #0xe11
    5a3c:	52800080 	mov	w0, #0x4                   	// #4
    5a40:	2a1403e5 	mov	w5, w20
    5a44:	94000c8b 	bl	8c70 <__android_log_print@plt>
    5a48:	b0000036 	adrp	x22, a000 <vsnprintf@plt+0x1100>
    5a4c:	913342d6 	add	x22, x22, #0xcd0
    5a50:	aa1603e0 	mov	x0, x22
    5a54:	94000cbb 	bl	8d40 <pthread_mutex_lock@plt>
    5a58:	390022b4 	strb	w20, [x21, #8]
    5a5c:	aa1603e0 	mov	x0, x22
    5a60:	94000cbc 	bl	8d50 <pthread_mutex_unlock@plt>
    5a64:	12001e88 	and	w8, w20, #0xff
    5a68:	7100051f 	cmp	w8, #0x1
    5a6c:	54000220 	b.eq	5ab0 <__libc_init@plt-0x3150>  // b.none
    5a70:	350003c8 	cbnz	w8, 5ae8 <__libc_init@plt-0x3118>
    5a74:	2a1f03e0 	mov	w0, wzr
    5a78:	94000b5a 	bl	87e0 <__libc_init@plt-0x420>
    5a7c:	52800060 	mov	w0, #0x3                   	// #3
    5a80:	940009a7 	bl	811c <__libc_init@plt-0xae4>
    5a84:	5281a800 	mov	w0, #0xd40                 	// #3392
    5a88:	72a00060 	movk	w0, #0x3, lsl #16
    5a8c:	94000ca1 	bl	8d10 <usleep@plt>
    5a90:	52800020 	mov	w0, #0x1                   	// #1
    5a94:	940009a2 	bl	811c <__libc_init@plt-0xae4>
    5a98:	d0ffffe0 	adrp	x0, 3000 <__libc_init@plt-0x5c00>
    5a9c:	91341800 	add	x0, x0, #0xd06
    5aa0:	d0ffffe1 	adrp	x1, 3000 <__libc_init@plt-0x5c00>
    5aa4:	912e9c21 	add	x1, x1, #0xba7
    5aa8:	94000c9e 	bl	8d20 <property_set@plt>
    5aac:	1400000f 	b	5ae8 <__libc_init@plt-0x3118>
    5ab0:	d0ffffe0 	adrp	x0, 3000 <__libc_init@plt-0x5c00>
    5ab4:	91341800 	add	x0, x0, #0xd06
    5ab8:	d0ffffe1 	adrp	x1, 3000 <__libc_init@plt-0x5c00>
    5abc:	912a4c21 	add	x1, x1, #0xa93
    5ac0:	94000c98 	bl	8d20 <property_set@plt>
    5ac4:	52800060 	mov	w0, #0x3                   	// #3
    5ac8:	94000995 	bl	811c <__libc_init@plt-0xae4>
    5acc:	5281a800 	mov	w0, #0xd40                 	// #3392
    5ad0:	72a00060 	movk	w0, #0x3, lsl #16
    5ad4:	94000c8f 	bl	8d10 <usleep@plt>
    5ad8:	52800020 	mov	w0, #0x1                   	// #1
    5adc:	94000990 	bl	811c <__libc_init@plt-0xae4>
    5ae0:	52801fe0 	mov	w0, #0xff                  	// #255
    5ae4:	94000b3f 	bl	87e0 <__libc_init@plt-0x420>
    5ae8:	2a1f03e8 	mov	w8, wzr
    5aec:	6f00e400 	movi	v0.2d, #0x0
    5af0:	3900827f 	strb	wzr, [x19, #32]
    5af4:	ad000260 	stp	q0, q0, [x19]
    5af8:	b9002668 	str	w8, [x19, #36]
    5afc:	a9424ff4 	ldp	x20, x19, [sp, #32]
    5b00:	a94157f6 	ldp	x22, x21, [sp, #16]
    5b04:	a8c37bfd 	ldp	x29, x30, [sp], #48
    5b08:	d65f03c0 	ret
    5b0c:	6f00e400 	movi	v0.2d, #0x0
    5b10:	39402009 	ldrb	w9, [x0, #8]
    5b14:	3900811f 	strb	wzr, [x8, #32]
    5b18:	ad000100 	stp	q0, q0, [x8]
    5b1c:	39008509 	strb	w9, [x8, #33]
    5b20:	d65f03c0 	ret
    5b24:	a9be7bfd 	stp	x29, x30, [sp, #-32]!
    5b28:	f9000bf3 	str	x19, [sp, #16]
    5b2c:	910003fd 	mov	x29, sp
    5b30:	aa0003f3 	mov	x19, x0
    5b34:	aa0003e1 	mov	x1, x0
    5b38:	f8428c28 	ldr	x8, [x1, #40]!
    5b3c:	b40000a8 	cbz	x8, 5b50 <__libc_init@plt-0x30b0>
    5b40:	f9400109 	ldr	x9, [x8]
    5b44:	f85e8129 	ldur	x9, [x9, #-24]
    5b48:	8b090100 	add	x0, x8, x9
    5b4c:	94000c65 	bl	8ce0 <_ZNK7android7RefBase9decStrongEPKv@plt>
    5b50:	f8420e68 	ldr	x8, [x19, #32]!
    5b54:	b4000108 	cbz	x8, 5b74 <__libc_init@plt-0x308c>
    5b58:	f9400109 	ldr	x9, [x8]
    5b5c:	f85e8129 	ldur	x9, [x9, #-24]
    5b60:	8b090100 	add	x0, x8, x9
    5b64:	aa1303e1 	mov	x1, x19
    5b68:	f9400bf3 	ldr	x19, [sp, #16]
    5b6c:	a8c27bfd 	ldp	x29, x30, [sp], #32
    5b70:	14000c5c 	b	8ce0 <_ZNK7android7RefBase9decStrongEPKv@plt>
    5b74:	f9400bf3 	ldr	x19, [sp, #16]
    5b78:	a8c27bfd 	ldp	x29, x30, [sp], #32
    5b7c:	d65f03c0 	ret
    5b80:	a9bd7bfd 	stp	x29, x30, [sp, #-48]!
    5b84:	f9000bf5 	str	x21, [sp, #16]
    5b88:	a9024ff4 	stp	x20, x19, [sp, #32]
    5b8c:	910003fd 	mov	x29, sp
    5b90:	aa0003f3 	mov	x19, x0
    5b94:	a940d414 	ldp	x20, x21, [x0, #8]
    5b98:	eb1402a8 	subs	x8, x21, x20
    5b9c:	54000320 	b.eq	5c00 <__libc_init@plt-0x3000>  // b.none
    5ba0:	f940126b 	ldr	x11, [x19, #32]
    5ba4:	d346fd69 	lsr	x9, x11, #6
    5ba8:	927dd929 	and	x9, x9, #0x3fffffffffffff8
    5bac:	8b09028a 	add	x10, x20, x9
    5bb0:	aa1303e9 	mov	x9, x19
    5bb4:	f940014c 	ldr	x12, [x10]
    5bb8:	f8428d2d 	ldr	x13, [x9, #40]!
    5bbc:	8b0b01ad 	add	x13, x13, x11
    5bc0:	d346fdae 	lsr	x14, x13, #6
    5bc4:	927dd9ce 	and	x14, x14, #0x3fffffffffffff8
    5bc8:	f86e6a8e 	ldr	x14, [x20, x14]
    5bcc:	9240216b 	and	x11, x11, #0x1ff
    5bd0:	924021ad 	and	x13, x13, #0x1ff
    5bd4:	8b0b0d8c 	add	x12, x12, x11, lsl #3
    5bd8:	8b0d0dcb 	add	x11, x14, x13, lsl #3
    5bdc:	eb0c017f 	cmp	x11, x12
    5be0:	54000120 	b.eq	5c04 <__libc_init@plt-0x2ffc>  // b.none
    5be4:	f940014d 	ldr	x13, [x10]
    5be8:	9100218c 	add	x12, x12, #0x8
    5bec:	cb0d018d 	sub	x13, x12, x13
    5bf0:	f14005bf 	cmp	x13, #0x1, lsl #12
    5bf4:	54ffff41 	b.ne	5bdc <__libc_init@plt-0x3024>  // b.any
    5bf8:	f8408d4c 	ldr	x12, [x10, #8]!
    5bfc:	17fffff8 	b	5bdc <__libc_init@plt-0x3024>
    5c00:	9100a269 	add	x9, x19, #0x28
    5c04:	9343fd08 	asr	x8, x8, #3
    5c08:	f1000d1f 	cmp	x8, #0x3
    5c0c:	f900013f 	str	xzr, [x9]
    5c10:	54000143 	b.cc	5c38 <__libc_init@plt-0x2fc8>  // b.lo, b.ul, b.last
    5c14:	f9400280 	ldr	x0, [x20]
    5c18:	94000c12 	bl	8c60 <_ZdlPv@plt>
    5c1c:	a940d668 	ldp	x8, x21, [x19, #8]
    5c20:	91002114 	add	x20, x8, #0x8
    5c24:	cb1402a8 	sub	x8, x21, x20
    5c28:	9343fd08 	asr	x8, x8, #3
    5c2c:	f100091f 	cmp	x8, #0x2
    5c30:	f9000674 	str	x20, [x19, #8]
    5c34:	54ffff08 	b.hi	5c14 <__libc_init@plt-0x2fec>  // b.pmore
    5c38:	f100051f 	cmp	x8, #0x1
    5c3c:	540000a0 	b.eq	5c50 <__libc_init@plt-0x2fb0>  // b.none
    5c40:	f100091f 	cmp	x8, #0x2
    5c44:	540000a1 	b.ne	5c58 <__libc_init@plt-0x2fa8>  // b.any
    5c48:	52804008 	mov	w8, #0x200                 	// #512
    5c4c:	14000002 	b	5c54 <__libc_init@plt-0x2fac>
    5c50:	52802008 	mov	w8, #0x100                 	// #256
    5c54:	f9001268 	str	x8, [x19, #32]
    5c58:	eb15029f 	cmp	x20, x21
    5c5c:	540001a0 	b.eq	5c90 <__libc_init@plt-0x2f70>  // b.none
    5c60:	f8408680 	ldr	x0, [x20], #8
    5c64:	94000bff 	bl	8c60 <_ZdlPv@plt>
    5c68:	eb1402bf 	cmp	x21, x20
    5c6c:	54ffffa1 	b.ne	5c60 <__libc_init@plt-0x2fa0>  // b.any
    5c70:	a940a269 	ldp	x9, x8, [x19, #8]
    5c74:	eb090109 	subs	x9, x8, x9
    5c78:	540000c0 	b.eq	5c90 <__libc_init@plt-0x2f70>  // b.none
    5c7c:	d1002129 	sub	x9, x9, #0x8
    5c80:	9280000a 	mov	x10, #0xffffffffffffffff    	// #-1
    5c84:	ca490d49 	eor	x9, x10, x9, lsr #3
    5c88:	8b090d08 	add	x8, x8, x9, lsl #3
    5c8c:	f9000a68 	str	x8, [x19, #16]
    5c90:	f9400260 	ldr	x0, [x19]
    5c94:	b40000a0 	cbz	x0, 5ca8 <__libc_init@plt-0x2f58>
    5c98:	a9424ff4 	ldp	x20, x19, [sp, #32]
    5c9c:	f9400bf5 	ldr	x21, [sp, #16]
    5ca0:	a8c37bfd 	ldp	x29, x30, [sp], #48
    5ca4:	14000bef 	b	8c60 <_ZdlPv@plt>
    5ca8:	a9424ff4 	ldp	x20, x19, [sp, #32]
    5cac:	f9400bf5 	ldr	x21, [sp, #16]
    5cb0:	a8c37bfd 	ldp	x29, x30, [sp], #48
    5cb4:	d65f03c0 	ret
    5cb8:	d10743ff 	sub	sp, sp, #0x1d0
    5cbc:	a9177bfd 	stp	x29, x30, [sp, #368]
    5cc0:	a9186ffc 	stp	x28, x27, [sp, #384]
    5cc4:	a91967fa 	stp	x26, x25, [sp, #400]
    5cc8:	a91a5ff8 	stp	x24, x23, [sp, #416]
    5ccc:	a91b57f6 	stp	x22, x21, [sp, #432]
    5cd0:	a91c4ff4 	stp	x20, x19, [sp, #448]
    5cd4:	9105c3fd 	add	x29, sp, #0x170
    5cd8:	d53bd048 	mrs	x8, tpidr_el0
    5cdc:	f90007e8 	str	x8, [sp, #8]
    5ce0:	f9401508 	ldr	x8, [x8, #40]
    5ce4:	f81f03a8 	stur	x8, [x29, #-16]
    5ce8:	d0ffffe1 	adrp	x1, 3000 <__libc_init@plt-0x5c00>
    5cec:	911e5421 	add	x1, x1, #0x795
    5cf0:	528001e0 	mov	w0, #0xf                   	// #15
    5cf4:	aa1f03e2 	mov	x2, xzr
    5cf8:	aa1f03e3 	mov	x3, xzr
    5cfc:	aa1f03e4 	mov	x4, xzr
    5d00:	94000c18 	bl	8d60 <prctl@plt>
    5d04:	d0ffffe1 	adrp	x1, 3000 <__libc_init@plt-0x5c00>
    5d08:	912e0421 	add	x1, x1, #0xb81
    5d0c:	d0ffffe2 	adrp	x2, 3000 <__libc_init@plt-0x5c00>
    5d10:	912f6442 	add	x2, x2, #0xbd9
    5d14:	d0ffffe3 	adrp	x3, 3000 <__libc_init@plt-0x5c00>
    5d18:	91218063 	add	x3, x3, #0x860
    5d1c:	52800080 	mov	w0, #0x4                   	// #4
    5d20:	94000bd4 	bl	8c70 <__android_log_print@plt>
    5d24:	b0000034 	adrp	x20, a000 <vsnprintf@plt+0x1100>
    5d28:	3975e288 	ldrb	w8, [x20, #3448]
    5d2c:	7100051f 	cmp	w8, #0x1
    5d30:	54003221 	b.ne	6374 <__libc_init@plt-0x288c>  // b.any
    5d34:	b000003a 	adrp	x26, a000 <vsnprintf@plt+0x1100>
    5d38:	b0000035 	adrp	x21, a000 <vsnprintf@plt+0x1100>
    5d3c:	d0fffff3 	adrp	x19, 3000 <__libc_init@plt-0x5c00>
    5d40:	912e0673 	add	x19, x19, #0xb81
    5d44:	d0fffff8 	adrp	x24, 3000 <__libc_init@plt-0x5c00>
    5d48:	91218318 	add	x24, x24, #0x860
    5d4c:	d0ffffe8 	adrp	x8, 3000 <__libc_init@plt-0x5c00>
    5d50:	3dc39500 	ldr	q0, [x8, #3664]
    5d54:	3d8007e0 	str	q0, [sp, #16]
    5d58:	b0000036 	adrp	x22, a000 <vsnprintf@plt+0x1100>
    5d5c:	9133f2d6 	add	x22, x22, #0xcfc
    5d60:	d0fffff7 	adrp	x23, 3000 <__libc_init@plt-0x5c00>
    5d64:	913232f7 	add	x23, x23, #0xc8c
    5d68:	d0fffffc 	adrp	x28, 3000 <__libc_init@plt-0x5c00>
    5d6c:	912bb79c 	add	x28, x28, #0xaed
    5d70:	d0fffffb 	adrp	x27, 3000 <__libc_init@plt-0x5c00>
    5d74:	9136ef7b 	add	x27, x27, #0xdbb
    5d78:	1400000c 	b	5da8 <__libc_init@plt-0x2e58>
    5d7c:	d101c3a0 	sub	x0, x29, #0x70
    5d80:	94000bfc 	bl	8d70 <_ZN7android8hardware7details13return_statusD2Ev@plt>
    5d84:	6f00e400 	movi	v0.2d, #0x0
    5d88:	381803bf 	sturb	wzr, [x29, #-128]
    5d8c:	ad3b03a0 	stp	q0, q0, [x29, #-160]
    5d90:	d10283a0 	sub	x0, x29, #0xa0
    5d94:	94000bf7 	bl	8d70 <_ZN7android8hardware7details13return_statusD2Ev@plt>
    5d98:	5284e200 	mov	w0, #0x2710                	// #10000
    5d9c:	94000bdd 	bl	8d10 <usleep@plt>
    5da0:	3975e288 	ldrb	w8, [x20, #3448]
    5da4:	36002e88 	tbz	w8, #0, 6374 <__libc_init@plt-0x288c>
    5da8:	b94d0b48 	ldr	w8, [x26, #3336]
    5dac:	34000c28 	cbz	w8, 5f30 <__libc_init@plt-0x2cd0>
    5db0:	7100051f 	cmp	w8, #0x1
    5db4:	54000420 	b.eq	5e38 <__libc_init@plt-0x2dc8>  // b.none
    5db8:	7100091f 	cmp	w8, #0x2
    5dbc:	54fffee1 	b.ne	5d98 <__libc_init@plt-0x2e68>  // b.any
    5dc0:	52800080 	mov	w0, #0x4                   	// #4
    5dc4:	aa1303e1 	mov	x1, x19
    5dc8:	d0ffffe2 	adrp	x2, 3000 <__libc_init@plt-0x5c00>
    5dcc:	912ddc42 	add	x2, x2, #0xb77
    5dd0:	aa1b03e3 	mov	x3, x27
    5dd4:	94000ba7 	bl	8c70 <__android_log_print@plt>
    5dd8:	94000659 	bl	773c <__libc_init@plt-0x14c4>
    5ddc:	b0000028 	adrp	x8, a000 <vsnprintf@plt+0x1100>
    5de0:	3973e108 	ldrb	w8, [x8, #3320]
    5de4:	7100011f 	cmp	w8, #0x0
    5de8:	1a9f07e8 	cset	w8, ne	// ne = any
    5dec:	6f00e400 	movi	v0.2d, #0x0
    5df0:	ad3e03a0 	stp	q0, q0, [x29, #-64]
    5df4:	381e03bf 	sturb	wzr, [x29, #-32]
    5df8:	b81e43a8 	stur	w8, [x29, #-28]
    5dfc:	d10103a0 	sub	x0, x29, #0x40
    5e00:	94000be0 	bl	8d80 <_ZNK7android8hardware7details13return_status16onValueRetrievalEv@plt>
    5e04:	b85e43a0 	ldur	w0, [x29, #-28]
    5e08:	94000641 	bl	770c <__libc_init@plt-0x14f4>
    5e0c:	d10103a0 	sub	x0, x29, #0x40
    5e10:	94000bd8 	bl	8d70 <_ZN7android8hardware7details13return_statusD2Ev@plt>
    5e14:	52816ae0 	mov	w0, #0xb57                 	// #2903
    5e18:	94000643 	bl	7724 <__libc_init@plt-0x14dc>
    5e1c:	94000645 	bl	7730 <__libc_init@plt-0x14d0>
    5e20:	9400064a 	bl	7748 <__libc_init@plt-0x14b8>
    5e24:	712d5c1f 	cmp	w0, #0xb57
    5e28:	54001fe0 	b.eq	6224 <__libc_init@plt-0x29dc>  // b.none
    5e2c:	5284e200 	mov	w0, #0x2710                	// #10000
    5e30:	94000bb8 	bl	8d10 <usleep@plt>
    5e34:	17fffffb 	b	5e20 <__libc_init@plt-0x2de0>
    5e38:	9101e3e8 	add	x8, sp, #0x78
    5e3c:	52800020 	mov	w0, #0x1                   	// #1
    5e40:	9400048b 	bl	706c <__libc_init@plt-0x1b94>
    5e44:	9101e3e0 	add	x0, sp, #0x78
    5e48:	94000bca 	bl	8d70 <_ZN7android8hardware7details13return_statusD2Ev@plt>
    5e4c:	294026c8 	ldp	w8, w9, [x22]
    5e50:	6b09011f 	cmp	w8, w9
    5e54:	54fffa21 	b.ne	5d98 <__libc_init@plt-0x2e68>  // b.any
    5e58:	910143e8 	add	x8, sp, #0x50
    5e5c:	2a1f03e0 	mov	w0, wzr
    5e60:	94000483 	bl	706c <__libc_init@plt-0x1b94>
    5e64:	910143e0 	add	x0, sp, #0x50
    5e68:	94000bc2 	bl	8d70 <_ZN7android8hardware7details13return_statusD2Ev@plt>
    5e6c:	94000634 	bl	773c <__libc_init@plt-0x14c4>
    5e70:	b0000028 	adrp	x8, a000 <vsnprintf@plt+0x1100>
    5e74:	f9468d00 	ldr	x0, [x8, #3352]
    5e78:	b40002e0 	cbz	x0, 5ed4 <__libc_init@plt-0x2d2c>
    5e7c:	f81e03bf 	stur	xzr, [x29, #-32]
    5e80:	6f00e400 	movi	v0.2d, #0x0
    5e84:	ad3e03a0 	stp	q0, q0, [x29, #-64]
    5e88:	f9400008 	ldr	x8, [x0]
    5e8c:	b94d72a2 	ldr	w2, [x21, #3440]
    5e90:	b0000029 	adrp	x9, a000 <vsnprintf@plt+0x1100>
    5e94:	b94cfd21 	ldr	w1, [x9, #3324]
    5e98:	f9403509 	ldr	x9, [x8, #104]
    5e9c:	d10103a8 	sub	x8, x29, #0x40
    5ea0:	d63f0120 	blr	x9
    5ea4:	b85c03a8 	ldur	w8, [x29, #-64]
    5ea8:	52800029 	mov	w9, #0x1                   	// #1
    5eac:	381e03a9 	sturb	w9, [x29, #-32]
    5eb0:	340000e8 	cbz	w8, 5ecc <__libc_init@plt-0x2d34>
    5eb4:	52800080 	mov	w0, #0x4                   	// #4
    5eb8:	aa1303e1 	mov	x1, x19
    5ebc:	d0ffffe2 	adrp	x2, 3000 <__libc_init@plt-0x5c00>
    5ec0:	91389042 	add	x2, x2, #0xe24
    5ec4:	aa1803e3 	mov	x3, x24
    5ec8:	94000b6a 	bl	8c70 <__android_log_print@plt>
    5ecc:	d10103a0 	sub	x0, x29, #0x40
    5ed0:	94000ba8 	bl	8d70 <_ZN7android8hardware7details13return_statusD2Ev@plt>
    5ed4:	b000003b 	adrp	x27, a000 <vsnprintf@plt+0x1100>
    5ed8:	9134237b 	add	x27, x27, #0xd08
    5edc:	b9400379 	ldr	w25, [x27]
    5ee0:	f9401f60 	ldr	x0, [x27, #56]
    5ee4:	94000b97 	bl	8d40 <pthread_mutex_lock@plt>
    5ee8:	f9401f60 	ldr	x0, [x27, #56]
    5eec:	b900037f 	str	wzr, [x27]
    5ef0:	94000b98 	bl	8d50 <pthread_mutex_unlock@plt>
    5ef4:	b9400365 	ldr	w5, [x27]
    5ef8:	52800080 	mov	w0, #0x4                   	// #4
    5efc:	aa1303e1 	mov	x1, x19
    5f00:	aa1703e2 	mov	x2, x23
    5f04:	aa1c03e3 	mov	x3, x28
    5f08:	2a1903e4 	mov	w4, w25
    5f0c:	94000b59 	bl	8c70 <__android_log_print@plt>
    5f10:	6f00e400 	movi	v0.2d, #0x0
    5f14:	ad0103e0 	stp	q0, q0, [sp, #32]
    5f18:	390103ff 	strb	wzr, [sp, #64]
    5f1c:	910083e0 	add	x0, sp, #0x20
    5f20:	94000b94 	bl	8d70 <_ZN7android8hardware7details13return_statusD2Ev@plt>
    5f24:	d0fffffb 	adrp	x27, 3000 <__libc_init@plt-0x5c00>
    5f28:	9136ef7b 	add	x27, x27, #0xdbb
    5f2c:	17ffff9b 	b	5d98 <__libc_init@plt-0x2e68>
    5f30:	b0000028 	adrp	x8, a000 <vsnprintf@plt+0x1100>
    5f34:	f9469519 	ldr	x25, [x8, #3368]
    5f38:	a93c7fbf 	stp	xzr, xzr, [x29, #-64]
    5f3c:	d10103a1 	sub	x1, x29, #0x40
    5f40:	2a1f03e0 	mov	w0, wzr
    5f44:	94000b93 	bl	8d90 <clock_gettime@plt>
    5f48:	a97c23a9 	ldp	x9, x8, [x29, #-64]
    5f4c:	529e100a 	mov	w10, #0xf080                	// #61568
    5f50:	72a05f4a 	movk	w10, #0x2fa, lsl #16
    5f54:	8b0a0108 	add	x8, x8, x10
    5f58:	5299400b 	mov	w11, #0xca00                	// #51712
    5f5c:	72a7734b 	movk	w11, #0x3b9a, lsl #16
    5f60:	9acb0d0a 	sdiv	x10, x8, x11
    5f64:	8b090149 	add	x9, x10, x9
    5f68:	9b0ba148 	msub	x8, x10, x11, x8
    5f6c:	a93c23a9 	stp	x9, x8, [x29, #-64]
    5f70:	d10103a1 	sub	x1, x29, #0x40
    5f74:	aa1903e0 	mov	x0, x25
    5f78:	94000b8a 	bl	8da0 <sem_timedwait@plt>
    5f7c:	f946baa4 	ldr	x4, [x21, #3440]
    5f80:	b4fff104 	cbz	x4, 5da0 <__libc_init@plt-0x2e60>
    5f84:	aa1303e1 	mov	x1, x19
    5f88:	aa1403f7 	mov	x23, x20
    5f8c:	aa1a03f4 	mov	x20, x26
    5f90:	aa1503fc 	mov	x28, x21
    5f94:	52800080 	mov	w0, #0x4                   	// #4
    5f98:	d0ffffe2 	adrp	x2, 3000 <__libc_init@plt-0x5c00>
    5f9c:	91328042 	add	x2, x2, #0xca0
    5fa0:	aa1803fb 	mov	x27, x24
    5fa4:	aa1803e3 	mov	x3, x24
    5fa8:	94000b32 	bl	8c70 <__android_log_print@plt>
    5fac:	b0000028 	adrp	x8, a000 <vsnprintf@plt+0x1100>
    5fb0:	f9469900 	ldr	x0, [x8, #3376]
    5fb4:	94000b63 	bl	8d40 <pthread_mutex_lock@plt>
    5fb8:	b000002b 	adrp	x11, a000 <vsnprintf@plt+0x1100>
    5fbc:	9135416b 	add	x11, x11, #0xd50
    5fc0:	3cc18160 	ldur	q0, [x11, #24]
    5fc4:	f9400168 	ldr	x8, [x11]
    5fc8:	9e660009 	fmov	x9, d0
    5fcc:	d346fd2a 	lsr	x10, x9, #6
    5fd0:	927dd94a 	and	x10, x10, #0x3fffffffffffff8
    5fd4:	3dc007e1 	ldr	q1, [sp, #16]
    5fd8:	4ee18400 	add	v0.2d, v0.2d, v1.2d
    5fdc:	f86a690a 	ldr	x10, [x8, x10]
    5fe0:	92402129 	and	x9, x9, #0x1ff
    5fe4:	f8697959 	ldr	x25, [x10, x9, lsl #3]
    5fe8:	9e660009 	fmov	x9, d0
    5fec:	f110013f 	cmp	x9, #0x400
    5ff0:	3c818160 	stur	q0, [x11, #24]
    5ff4:	54000163 	b.cc	6020 <__libc_init@plt-0x2be0>  // b.lo, b.ul, b.last
    5ff8:	f9400100 	ldr	x0, [x8]
    5ffc:	94000b19 	bl	8c60 <_ZdlPv@plt>
    6000:	9000002a 	adrp	x10, a000 <vsnprintf@plt+0x1100>
    6004:	9135414a 	add	x10, x10, #0xd50
    6008:	f9400148 	ldr	x8, [x10]
    600c:	f9400d49 	ldr	x9, [x10, #24]
    6010:	91002108 	add	x8, x8, #0x8
    6014:	d1080129 	sub	x9, x9, #0x200
    6018:	f9000148 	str	x8, [x10]
    601c:	f9000d49 	str	x9, [x10, #24]
    6020:	39401328 	ldrb	w8, [x25, #4]
    6024:	90000029 	adrp	x9, a000 <vsnprintf@plt+0x1100>
    6028:	91344129 	add	x9, x9, #0xd10
    602c:	39001128 	strb	w8, [x9, #4]
    6030:	b9400328 	ldr	w8, [x25]
    6034:	b9000128 	str	w8, [x9]
    6038:	f9400535 	ldr	x21, [x9, #8]
    603c:	aa1903fa 	mov	x26, x25
    6040:	f8408f58 	ldr	x24, [x26, #8]!
    6044:	b40000f8 	cbz	x24, 6060 <__libc_init@plt-0x2ba0>
    6048:	f9400308 	ldr	x8, [x24]
    604c:	f85e8108 	ldur	x8, [x8, #-24]
    6050:	8b080300 	add	x0, x24, x8
    6054:	90000021 	adrp	x1, a000 <vsnprintf@plt+0x1100>
    6058:	91346021 	add	x1, x1, #0xd18
    605c:	94000af9 	bl	8c40 <_ZNK7android7RefBase9incStrongEPKv@plt>
    6060:	b40000f5 	cbz	x21, 607c <__libc_init@plt-0x2b84>
    6064:	f94002a8 	ldr	x8, [x21]
    6068:	f85e8108 	ldur	x8, [x8, #-24]
    606c:	8b0802a0 	add	x0, x21, x8
    6070:	90000021 	adrp	x1, a000 <vsnprintf@plt+0x1100>
    6074:	91346021 	add	x1, x1, #0xd18
    6078:	94000b1a 	bl	8ce0 <_ZNK7android7RefBase9decStrongEPKv@plt>
    607c:	90000028 	adrp	x8, a000 <vsnprintf@plt+0x1100>
    6080:	f9468d08 	ldr	x8, [x8, #3352]
    6084:	eb0802bf 	cmp	x21, x8
    6088:	54000040 	b.eq	6090 <__libc_init@plt-0x2b70>  // b.none
    608c:	94000b49 	bl	8db0 <_ZN7android14sp_report_raceEv@plt>
    6090:	90000028 	adrp	x8, a000 <vsnprintf@plt+0x1100>
    6094:	f9068d18 	str	x24, [x8, #3352]
    6098:	f9400348 	ldr	x8, [x26]
    609c:	aa1c03f5 	mov	x21, x28
    60a0:	b40000c8 	cbz	x8, 60b8 <__libc_init@plt-0x2b48>
    60a4:	f9400109 	ldr	x9, [x8]
    60a8:	f85e8129 	ldur	x9, [x9, #-24]
    60ac:	8b090100 	add	x0, x8, x9
    60b0:	aa1a03e1 	mov	x1, x26
    60b4:	94000b0b 	bl	8ce0 <_ZNK7android7RefBase9decStrongEPKv@plt>
    60b8:	aa1903e0 	mov	x0, x25
    60bc:	94000ae9 	bl	8c60 <_ZdlPv@plt>
    60c0:	f84342c0 	ldur	x0, [x22, #52]
    60c4:	94000b23 	bl	8d50 <pthread_mutex_unlock@plt>
    60c8:	394062c4 	ldrb	w4, [x22, #24]
    60cc:	b94016c5 	ldr	w5, [x22, #20]
    60d0:	b94002c8 	ldr	w8, [x22]
    60d4:	7100009f 	cmp	w4, #0x0
    60d8:	5a8514a9 	cneg	w9, w5, eq	// eq = none
    60dc:	0b080126 	add	w6, w9, w8
    60e0:	b90006c6 	str	w6, [x22, #4]
    60e4:	52800080 	mov	w0, #0x4                   	// #4
    60e8:	aa1303e1 	mov	x1, x19
    60ec:	b0ffffe2 	adrp	x2, 3000 <__libc_init@plt-0x5c00>
    60f0:	911c4842 	add	x2, x2, #0x712
    60f4:	aa1b03f8 	mov	x24, x27
    60f8:	aa1b03e3 	mov	x3, x27
    60fc:	94000add 	bl	8c70 <__android_log_print@plt>
    6100:	f841c2c0 	ldur	x0, [x22, #28]
    6104:	aa1403fa 	mov	x26, x20
    6108:	aa1703f4 	mov	x20, x23
    610c:	52800037 	mov	w23, #0x1                   	// #1
    6110:	b0fffffb 	adrp	x27, 3000 <__libc_init@plt-0x5c00>
    6114:	9136ef7b 	add	x27, x27, #0xdbb
    6118:	b40002c0 	cbz	x0, 6170 <__libc_init@plt-0x2a90>
    611c:	f81e03bf 	stur	xzr, [x29, #-32]
    6120:	6f00e400 	movi	v0.2d, #0x0
    6124:	ad3e03a0 	stp	q0, q0, [x29, #-64]
    6128:	f9400008 	ldr	x8, [x0]
    612c:	b94d72a2 	ldr	w2, [x21, #3440]
    6130:	90000029 	adrp	x9, a000 <vsnprintf@plt+0x1100>
    6134:	b94cfd21 	ldr	w1, [x9, #3324]
    6138:	f9403509 	ldr	x9, [x8, #104]
    613c:	d10103a8 	sub	x8, x29, #0x40
    6140:	d63f0120 	blr	x9
    6144:	b85c03a8 	ldur	w8, [x29, #-64]
    6148:	381e03b7 	sturb	w23, [x29, #-32]
    614c:	340000e8 	cbz	w8, 6168 <__libc_init@plt-0x2a98>
    6150:	52800080 	mov	w0, #0x4                   	// #4
    6154:	aa1303e1 	mov	x1, x19
    6158:	b0ffffe2 	adrp	x2, 3000 <__libc_init@plt-0x5c00>
    615c:	91389042 	add	x2, x2, #0xe24
    6160:	aa1803e3 	mov	x3, x24
    6164:	94000ac3 	bl	8c70 <__android_log_print@plt>
    6168:	d10103a0 	sub	x0, x29, #0x40
    616c:	94000b01 	bl	8d70 <_ZN7android8hardware7details13return_statusD2Ev@plt>
    6170:	90000037 	adrp	x23, a000 <vsnprintf@plt+0x1100>
    6174:	9133e2f7 	add	x23, x23, #0xcf8
    6178:	5280003c 	mov	w28, #0x1                   	// #1
    617c:	394072e8 	ldrb	w8, [x23, #28]
    6180:	394002e9 	ldrb	w9, [x23]
    6184:	7100011f 	cmp	w8, #0x0
    6188:	1a9f17ea 	cset	w10, eq	// eq = none
    618c:	7100013f 	cmp	w9, #0x0
    6190:	1a8a0108 	csel	w8, w8, w10, eq	// eq = none
    6194:	6f00e400 	movi	v0.2d, #0x0
    6198:	ad3e03a0 	stp	q0, q0, [x29, #-64]
    619c:	13001d08 	sxtb	w8, w8
    61a0:	381e03bf 	sturb	wzr, [x29, #-32]
    61a4:	b81e43a8 	stur	w8, [x29, #-28]
    61a8:	d10103a0 	sub	x0, x29, #0x40
    61ac:	94000af5 	bl	8d80 <_ZNK7android8hardware7details13return_status16onValueRetrievalEv@plt>
    61b0:	b85e43a0 	ldur	w0, [x29, #-28]
    61b4:	94000556 	bl	770c <__libc_init@plt-0x14f4>
    61b8:	d10103a0 	sub	x0, x29, #0x40
    61bc:	94000aed 	bl	8d70 <_ZN7android8hardware7details13return_statusD2Ev@plt>
    61c0:	b9401ae0 	ldr	w0, [x23, #24]
    61c4:	94000558 	bl	7724 <__libc_init@plt-0x14dc>
    61c8:	9400055a 	bl	7730 <__libc_init@plt-0x14d0>
    61cc:	b94012f9 	ldr	w25, [x23, #16]
    61d0:	f94026e0 	ldr	x0, [x23, #72]
    61d4:	94000adb 	bl	8d40 <pthread_mutex_lock@plt>
    61d8:	f94026e0 	ldr	x0, [x23, #72]
    61dc:	b90012fc 	str	w28, [x23, #16]
    61e0:	94000adc 	bl	8d50 <pthread_mutex_unlock@plt>
    61e4:	b94012e5 	ldr	w5, [x23, #16]
    61e8:	52800080 	mov	w0, #0x4                   	// #4
    61ec:	aa1303e1 	mov	x1, x19
    61f0:	b0fffff7 	adrp	x23, 3000 <__libc_init@plt-0x5c00>
    61f4:	913232f7 	add	x23, x23, #0xc8c
    61f8:	aa1703e2 	mov	x2, x23
    61fc:	b0fffffc 	adrp	x28, 3000 <__libc_init@plt-0x5c00>
    6200:	912bb79c 	add	x28, x28, #0xaed
    6204:	aa1c03e3 	mov	x3, x28
    6208:	2a1903e4 	mov	w4, w25
    620c:	94000a99 	bl	8c70 <__android_log_print@plt>
    6210:	6f00e400 	movi	v0.2d, #0x0
    6214:	ad0503e0 	stp	q0, q0, [sp, #160]
    6218:	390303ff 	strb	wzr, [sp, #192]
    621c:	910283e0 	add	x0, sp, #0xa0
    6220:	17fffedd 	b	5d94 <__libc_init@plt-0x2e6c>
    6224:	94000546 	bl	773c <__libc_init@plt-0x14c4>
    6228:	52800080 	mov	w0, #0x4                   	// #4
    622c:	aa1303e1 	mov	x1, x19
    6230:	b0ffffe2 	adrp	x2, 3000 <__libc_init@plt-0x5c00>
    6234:	91308042 	add	x2, x2, #0xc20
    6238:	aa1b03e3 	mov	x3, x27
    623c:	52816ae4 	mov	w4, #0xb57                 	// #2903
    6240:	94000a8c 	bl	8c70 <__android_log_print@plt>
    6244:	90000028 	adrp	x8, a000 <vsnprintf@plt+0x1100>
    6248:	3973e108 	ldrb	w8, [x8, #3320]
    624c:	7100011f 	cmp	w8, #0x0
    6250:	1a9f17e8 	cset	w8, eq	// eq = none
    6254:	6f00e400 	movi	v0.2d, #0x0
    6258:	ad3e03a0 	stp	q0, q0, [x29, #-64]
    625c:	381e03bf 	sturb	wzr, [x29, #-32]
    6260:	b81e43a8 	stur	w8, [x29, #-28]
    6264:	d10103a0 	sub	x0, x29, #0x40
    6268:	94000ac6 	bl	8d80 <_ZNK7android8hardware7details13return_status16onValueRetrievalEv@plt>
    626c:	b85e43a0 	ldur	w0, [x29, #-28]
    6270:	94000527 	bl	770c <__libc_init@plt-0x14f4>
    6274:	d10103a0 	sub	x0, x29, #0x40
    6278:	94000abe 	bl	8d70 <_ZN7android8hardware7details13return_statusD2Ev@plt>
    627c:	5280b560 	mov	w0, #0x5ab                 	// #1451
    6280:	94000529 	bl	7724 <__libc_init@plt-0x14dc>
    6284:	9400052b 	bl	7730 <__libc_init@plt-0x14d0>
    6288:	94000530 	bl	7748 <__libc_init@plt-0x14b8>
    628c:	7116ac1f 	cmp	w0, #0x5ab
    6290:	54000080 	b.eq	62a0 <__libc_init@plt-0x2960>  // b.none
    6294:	5284e200 	mov	w0, #0x2710                	// #10000
    6298:	94000a9e 	bl	8d10 <usleep@plt>
    629c:	17fffffb 	b	6288 <__libc_init@plt-0x2978>
    62a0:	52800080 	mov	w0, #0x4                   	// #4
    62a4:	aa1303e1 	mov	x1, x19
    62a8:	b0ffffe2 	adrp	x2, 3000 <__libc_init@plt-0x5c00>
    62ac:	912f8842 	add	x2, x2, #0xbe2
    62b0:	aa1b03e3 	mov	x3, x27
    62b4:	5280b564 	mov	w4, #0x5ab                 	// #1451
    62b8:	94000a6e 	bl	8c70 <__android_log_print@plt>
    62bc:	94000520 	bl	773c <__libc_init@plt-0x14c4>
    62c0:	f843c2c0 	ldur	x0, [x22, #60]
    62c4:	94000a9f 	bl	8d40 <pthread_mutex_lock@plt>
    62c8:	f843c2c0 	ldur	x0, [x22, #60]
    62cc:	b90002df 	str	wzr, [x22]
    62d0:	94000aa0 	bl	8d50 <pthread_mutex_unlock@plt>
    62d4:	b9400ed9 	ldr	w25, [x22, #12]
    62d8:	f84442c0 	ldur	x0, [x22, #68]
    62dc:	94000a99 	bl	8d40 <pthread_mutex_lock@plt>
    62e0:	f84442c0 	ldur	x0, [x22, #68]
    62e4:	b9000edf 	str	wzr, [x22, #12]
    62e8:	94000a9a 	bl	8d50 <pthread_mutex_unlock@plt>
    62ec:	b9400ec5 	ldr	w5, [x22, #12]
    62f0:	52800080 	mov	w0, #0x4                   	// #4
    62f4:	aa1303e1 	mov	x1, x19
    62f8:	aa1703e2 	mov	x2, x23
    62fc:	aa1c03e3 	mov	x3, x28
    6300:	2a1903e4 	mov	w4, w25
    6304:	94000a5b 	bl	8c70 <__android_log_print@plt>
    6308:	6f00e400 	movi	v0.2d, #0x0
    630c:	ad3e03a0 	stp	q0, q0, [x29, #-64]
    6310:	381e03bf 	sturb	wzr, [x29, #-32]
    6314:	d10103a0 	sub	x0, x29, #0x40
    6318:	94000a96 	bl	8d70 <_ZN7android8hardware7details13return_statusD2Ev@plt>
    631c:	6f00e400 	movi	v0.2d, #0x0
    6320:	f84242c0 	ldur	x0, [x22, #36]
    6324:	b4ffd320 	cbz	x0, 5d88 <__libc_init@plt-0x2e78>
    6328:	f81b03bf 	stur	xzr, [x29, #-80]
    632c:	ad3c83a0 	stp	q0, q0, [x29, #-112]
    6330:	f9400008 	ldr	x8, [x0]
    6334:	90000029 	adrp	x9, a000 <vsnprintf@plt+0x1100>
    6338:	b94cfd21 	ldr	w1, [x9, #3324]
    633c:	f9403509 	ldr	x9, [x8, #104]
    6340:	d101c3a8 	sub	x8, x29, #0x70
    6344:	d63f0120 	blr	x9
    6348:	b85903a8 	ldur	w8, [x29, #-112]
    634c:	52800029 	mov	w9, #0x1                   	// #1
    6350:	381b03a9 	sturb	w9, [x29, #-80]
    6354:	34ffd148 	cbz	w8, 5d7c <__libc_init@plt-0x2e84>
    6358:	52800080 	mov	w0, #0x4                   	// #4
    635c:	aa1303e1 	mov	x1, x19
    6360:	b0ffffe2 	adrp	x2, 3000 <__libc_init@plt-0x5c00>
    6364:	91389042 	add	x2, x2, #0xe24
    6368:	aa1b03e3 	mov	x3, x27
    636c:	94000a41 	bl	8c70 <__android_log_print@plt>
    6370:	17fffe83 	b	5d7c <__libc_init@plt-0x2e84>
    6374:	b0ffffe1 	adrp	x1, 3000 <__libc_init@plt-0x5c00>
    6378:	912e0421 	add	x1, x1, #0xb81
    637c:	b0ffffe2 	adrp	x2, 3000 <__libc_init@plt-0x5c00>
    6380:	9121c042 	add	x2, x2, #0x870
    6384:	b0ffffe3 	adrp	x3, 3000 <__libc_init@plt-0x5c00>
    6388:	91218063 	add	x3, x3, #0x860
    638c:	52800080 	mov	w0, #0x4                   	// #4
    6390:	94000a38 	bl	8c70 <__android_log_print@plt>
    6394:	f94007e8 	ldr	x8, [sp, #8]
    6398:	f9401508 	ldr	x8, [x8, #40]
    639c:	f85f03a9 	ldur	x9, [x29, #-16]
    63a0:	eb09011f 	cmp	x8, x9
    63a4:	54000141 	b.ne	63cc <__libc_init@plt-0x2834>  // b.any
    63a8:	aa1f03e0 	mov	x0, xzr
    63ac:	a95c4ff4 	ldp	x20, x19, [sp, #448]
    63b0:	a95b57f6 	ldp	x22, x21, [sp, #432]
    63b4:	a95a5ff8 	ldp	x24, x23, [sp, #416]
    63b8:	a95967fa 	ldp	x26, x25, [sp, #400]
    63bc:	a9586ffc 	ldp	x28, x27, [sp, #384]
    63c0:	a9577bfd 	ldp	x29, x30, [sp, #368]
    63c4:	910743ff 	add	sp, sp, #0x1d0
    63c8:	d65f03c0 	ret
    63cc:	94000a49 	bl	8cf0 <__stack_chk_fail@plt>
    63d0:	d101c3ff 	sub	sp, sp, #0x70
    63d4:	a9037bfd 	stp	x29, x30, [sp, #48]
    63d8:	f90023f7 	str	x23, [sp, #64]
    63dc:	a90557f6 	stp	x22, x21, [sp, #80]
    63e0:	a9064ff4 	stp	x20, x19, [sp, #96]
    63e4:	9100c3fd 	add	x29, sp, #0x30
    63e8:	d53bd055 	mrs	x21, tpidr_el0
    63ec:	f94016a8 	ldr	x8, [x21, #40]
    63f0:	aa0003f3 	mov	x19, x0
    63f4:	91004000 	add	x0, x0, #0x10
    63f8:	f81f83a8 	stur	x8, [x29, #-8]
    63fc:	94000a29 	bl	8ca0 <_ZN7android7RefBaseC2Ev@plt>
    6400:	f0000008 	adrp	x8, 9000 <vsnprintf@plt+0x100>
    6404:	911d4108 	add	x8, x8, #0x750
    6408:	91034109 	add	x9, x8, #0xd0
    640c:	f9000268 	str	x8, [x19]
    6410:	f9000a69 	str	x9, [x19, #16]
    6414:	940004d0 	bl	7754 <__libc_init@plt-0x14ac>
    6418:	90000028 	adrp	x8, a000 <vsnprintf@plt+0x1100>
    641c:	52800036 	mov	w22, #0x1                   	// #1
    6420:	3935e116 	strb	w22, [x8, #3448]
    6424:	90000034 	adrp	x20, a000 <vsnprintf@plt+0x1100>
    6428:	9135f294 	add	x20, x20, #0xd7c
    642c:	aa1403e0 	mov	x0, x20
    6430:	2a1f03e1 	mov	w1, wzr
    6434:	2a1f03e2 	mov	w2, wzr
    6438:	94000a62 	bl	8dc0 <sem_init@plt>
    643c:	90000037 	adrp	x23, a000 <vsnprintf@plt+0x1100>
    6440:	9133e2f7 	add	x23, x23, #0xcf8
    6444:	90000028 	adrp	x8, a000 <vsnprintf@plt+0x1100>
    6448:	91363108 	add	x8, x8, #0xd8c
    644c:	a90322f4 	stp	x20, x8, [x23, #48]
    6450:	b0ffffe8 	adrp	x8, 3000 <__libc_init@plt-0x5c00>
    6454:	90000029 	adrp	x9, a000 <vsnprintf@plt+0x1100>
    6458:	9136d129 	add	x9, x9, #0xdb4
    645c:	9000002a 	adrp	x10, a000 <vsnprintf@plt+0x1100>
    6460:	9137714a 	add	x10, x10, #0xddc
    6464:	fd472500 	ldr	d0, [x8, #3656]
    6468:	a9042ae9 	stp	x9, x10, [x23, #64]
    646c:	390002f6 	strb	w22, [x23]
    6470:	fd000660 	str	d0, [x19, #8]
    6474:	52800200 	mov	w0, #0x10                  	// #16
    6478:	940004a8 	bl	7718 <__libc_init@plt-0x14e8>
    647c:	940004ca 	bl	77a4 <__libc_init@plt-0x145c>
    6480:	b90006ff 	str	wzr, [x23, #4]
    6484:	940004ae 	bl	773c <__libc_init@plt-0x14c4>
    6488:	b94012f3 	ldr	w19, [x23, #16]
    648c:	f94026e0 	ldr	x0, [x23, #72]
    6490:	94000a2c 	bl	8d40 <pthread_mutex_lock@plt>
    6494:	f94026e0 	ldr	x0, [x23, #72]
    6498:	b90012ff 	str	wzr, [x23, #16]
    649c:	94000a2d 	bl	8d50 <pthread_mutex_unlock@plt>
    64a0:	b94012e5 	ldr	w5, [x23, #16]
    64a4:	b0ffffe1 	adrp	x1, 3000 <__libc_init@plt-0x5c00>
    64a8:	912e0421 	add	x1, x1, #0xb81
    64ac:	b0ffffe2 	adrp	x2, 3000 <__libc_init@plt-0x5c00>
    64b0:	91323042 	add	x2, x2, #0xc8c
    64b4:	b0ffffe3 	adrp	x3, 3000 <__libc_init@plt-0x5c00>
    64b8:	912bb463 	add	x3, x3, #0xaed
    64bc:	52800080 	mov	w0, #0x4                   	// #4
    64c0:	2a1303e4 	mov	w4, w19
    64c4:	940009eb 	bl	8c70 <__android_log_print@plt>
    64c8:	6f00e400 	movi	v0.2d, #0x0
    64cc:	ad0003e0 	stp	q0, q0, [sp]
    64d0:	390083ff 	strb	wzr, [sp, #32]
    64d4:	910003e0 	mov	x0, sp
    64d8:	94000a26 	bl	8d70 <_ZN7android8hardware7details13return_statusD2Ev@plt>
    64dc:	52817548 	mov	w8, #0xbaa                 	// #2986
    64e0:	b9000ee8 	str	w8, [x23, #12]
    64e4:	90000020 	adrp	x0, a000 <vsnprintf@plt+0x1100>
    64e8:	91382000 	add	x0, x0, #0xe08
    64ec:	f0ffffe2 	adrp	x2, 5000 <__libc_init@plt-0x3c00>
    64f0:	9132e042 	add	x2, x2, #0xcb8
    64f4:	aa1f03e1 	mov	x1, xzr
    64f8:	aa1f03e3 	mov	x3, xzr
    64fc:	94000a35 	bl	8dd0 <pthread_create@plt>
    6500:	34000120 	cbz	w0, 6524 <__libc_init@plt-0x26dc>
    6504:	b0ffffe1 	adrp	x1, 3000 <__libc_init@plt-0x5c00>
    6508:	912e0421 	add	x1, x1, #0xb81
    650c:	b0ffffe2 	adrp	x2, 3000 <__libc_init@plt-0x5c00>
    6510:	9135a442 	add	x2, x2, #0xd69
    6514:	b0ffffe3 	adrp	x3, 3000 <__libc_init@plt-0x5c00>
    6518:	911b4863 	add	x3, x3, #0x6d2
    651c:	528000c0 	mov	w0, #0x6                   	// #6
    6520:	940009d4 	bl	8c70 <__android_log_print@plt>
    6524:	90000028 	adrp	x8, a000 <vsnprintf@plt+0x1100>
    6528:	f9470500 	ldr	x0, [x8, #3592]
    652c:	94000a2d 	bl	8de0 <pthread_detach@plt>
    6530:	f94016a8 	ldr	x8, [x21, #40]
    6534:	f85f83a9 	ldur	x9, [x29, #-8]
    6538:	eb09011f 	cmp	x8, x9
    653c:	540000e1 	b.ne	6558 <__libc_init@plt-0x26a8>  // b.any
    6540:	a9464ff4 	ldp	x20, x19, [sp, #96]
    6544:	a94557f6 	ldp	x22, x21, [sp, #80]
    6548:	f94023f7 	ldr	x23, [sp, #64]
    654c:	a9437bfd 	ldp	x29, x30, [sp, #48]
    6550:	9101c3ff 	add	sp, sp, #0x70
    6554:	d65f03c0 	ret
    6558:	940009e6 	bl	8cf0 <__stack_chk_fail@plt>
    655c:	a9be7bfd 	stp	x29, x30, [sp, #-32]!
    6560:	f9000bf3 	str	x19, [sp, #16]
    6564:	910003fd 	mov	x29, sp
    6568:	aa0003f3 	mov	x19, x0
    656c:	90000028 	adrp	x8, a000 <vsnprintf@plt+0x1100>
    6570:	f0000009 	adrp	x9, 9000 <vsnprintf@plt+0x100>
    6574:	911d4129 	add	x9, x9, #0x750
    6578:	9103412a 	add	x10, x9, #0xd0
    657c:	f9000009 	str	x9, [x0]
    6580:	f8010e6a 	str	x10, [x19, #16]!
    6584:	3935e11f 	strb	wzr, [x8, #3448]
    6588:	940004b8 	bl	7868 <__libc_init@plt-0x1398>
    658c:	90000020 	adrp	x0, a000 <vsnprintf@plt+0x1100>
    6590:	9135f000 	add	x0, x0, #0xd7c
    6594:	94000a17 	bl	8df0 <sem_destroy@plt>
    6598:	90000020 	adrp	x0, a000 <vsnprintf@plt+0x1100>
    659c:	91363000 	add	x0, x0, #0xd8c
    65a0:	940009e4 	bl	8d30 <pthread_mutex_destroy@plt>
    65a4:	90000020 	adrp	x0, a000 <vsnprintf@plt+0x1100>
    65a8:	9136d000 	add	x0, x0, #0xdb4
    65ac:	940009e1 	bl	8d30 <pthread_mutex_destroy@plt>
    65b0:	90000020 	adrp	x0, a000 <vsnprintf@plt+0x1100>
    65b4:	91377000 	add	x0, x0, #0xddc
    65b8:	940009de 	bl	8d30 <pthread_mutex_destroy@plt>
    65bc:	aa1303e0 	mov	x0, x19
    65c0:	f9400bf3 	ldr	x19, [sp, #16]
    65c4:	a8c27bfd 	ldp	x29, x30, [sp], #32
    65c8:	140009ce 	b	8d00 <_ZN7android7RefBaseD2Ev@plt>
    65cc:	a9be7bfd 	stp	x29, x30, [sp, #-32]!
    65d0:	f9000bf3 	str	x19, [sp, #16]
    65d4:	910003fd 	mov	x29, sp
    65d8:	90000028 	adrp	x8, a000 <vsnprintf@plt+0x1100>
    65dc:	f0000009 	adrp	x9, 9000 <vsnprintf@plt+0x100>
    65e0:	911d4129 	add	x9, x9, #0x750
    65e4:	9103412a 	add	x10, x9, #0xd0
    65e8:	f940000b 	ldr	x11, [x0]
    65ec:	f85e816b 	ldur	x11, [x11, #-24]
    65f0:	8b0b0013 	add	x19, x0, x11
    65f4:	f82b6809 	str	x9, [x0, x11]
    65f8:	f8010e6a 	str	x10, [x19, #16]!
    65fc:	3935e11f 	strb	wzr, [x8, #3448]
    6600:	9400049a 	bl	7868 <__libc_init@plt-0x1398>
    6604:	90000020 	adrp	x0, a000 <vsnprintf@plt+0x1100>
    6608:	9135f000 	add	x0, x0, #0xd7c
    660c:	940009f9 	bl	8df0 <sem_destroy@plt>
    6610:	90000020 	adrp	x0, a000 <vsnprintf@plt+0x1100>
    6614:	91363000 	add	x0, x0, #0xd8c
    6618:	940009c6 	bl	8d30 <pthread_mutex_destroy@plt>
    661c:	90000020 	adrp	x0, a000 <vsnprintf@plt+0x1100>
    6620:	9136d000 	add	x0, x0, #0xdb4
    6624:	940009c3 	bl	8d30 <pthread_mutex_destroy@plt>
    6628:	90000020 	adrp	x0, a000 <vsnprintf@plt+0x1100>
    662c:	91377000 	add	x0, x0, #0xddc
    6630:	940009c0 	bl	8d30 <pthread_mutex_destroy@plt>
    6634:	aa1303e0 	mov	x0, x19
    6638:	f9400bf3 	ldr	x19, [sp, #16]
    663c:	a8c27bfd 	ldp	x29, x30, [sp], #32
    6640:	140009b0 	b	8d00 <_ZN7android7RefBaseD2Ev@plt>
    6644:	a9be7bfd 	stp	x29, x30, [sp, #-32]!
    6648:	a9014ff4 	stp	x20, x19, [sp, #16]
    664c:	910003fd 	mov	x29, sp
    6650:	aa0003f3 	mov	x19, x0
    6654:	90000028 	adrp	x8, a000 <vsnprintf@plt+0x1100>
    6658:	f0000009 	adrp	x9, 9000 <vsnprintf@plt+0x100>
    665c:	911d4129 	add	x9, x9, #0x750
    6660:	9103412a 	add	x10, x9, #0xd0
    6664:	aa0003f4 	mov	x20, x0
    6668:	f9000009 	str	x9, [x0]
    666c:	f8010e8a 	str	x10, [x20, #16]!
    6670:	3935e11f 	strb	wzr, [x8, #3448]
    6674:	9400047d 	bl	7868 <__libc_init@plt-0x1398>
    6678:	90000020 	adrp	x0, a000 <vsnprintf@plt+0x1100>
    667c:	9135f000 	add	x0, x0, #0xd7c
    6680:	940009dc 	bl	8df0 <sem_destroy@plt>
    6684:	90000020 	adrp	x0, a000 <vsnprintf@plt+0x1100>
    6688:	91363000 	add	x0, x0, #0xd8c
    668c:	940009a9 	bl	8d30 <pthread_mutex_destroy@plt>
    6690:	90000020 	adrp	x0, a000 <vsnprintf@plt+0x1100>
    6694:	9136d000 	add	x0, x0, #0xdb4
    6698:	940009a6 	bl	8d30 <pthread_mutex_destroy@plt>
    669c:	90000020 	adrp	x0, a000 <vsnprintf@plt+0x1100>
    66a0:	91377000 	add	x0, x0, #0xddc
    66a4:	940009a3 	bl	8d30 <pthread_mutex_destroy@plt>
    66a8:	aa1403e0 	mov	x0, x20
    66ac:	94000995 	bl	8d00 <_ZN7android7RefBaseD2Ev@plt>
    66b0:	aa1303e0 	mov	x0, x19
    66b4:	a9414ff4 	ldp	x20, x19, [sp, #16]
    66b8:	a8c27bfd 	ldp	x29, x30, [sp], #32
    66bc:	14000969 	b	8c60 <_ZdlPv@plt>
    66c0:	a9be7bfd 	stp	x29, x30, [sp, #-32]!
    66c4:	a9014ff4 	stp	x20, x19, [sp, #16]
    66c8:	910003fd 	mov	x29, sp
    66cc:	90000028 	adrp	x8, a000 <vsnprintf@plt+0x1100>
    66d0:	f0000009 	adrp	x9, 9000 <vsnprintf@plt+0x100>
    66d4:	911d4129 	add	x9, x9, #0x750
    66d8:	9103412a 	add	x10, x9, #0xd0
    66dc:	f940000b 	ldr	x11, [x0]
    66e0:	f85e816b 	ldur	x11, [x11, #-24]
    66e4:	8b0b0013 	add	x19, x0, x11
    66e8:	aa1303f4 	mov	x20, x19
    66ec:	f9000269 	str	x9, [x19]
    66f0:	f8010e8a 	str	x10, [x20, #16]!
    66f4:	3935e11f 	strb	wzr, [x8, #3448]
    66f8:	9400045c 	bl	7868 <__libc_init@plt-0x1398>
    66fc:	90000020 	adrp	x0, a000 <vsnprintf@plt+0x1100>
    6700:	9135f000 	add	x0, x0, #0xd7c
    6704:	940009bb 	bl	8df0 <sem_destroy@plt>
    6708:	90000020 	adrp	x0, a000 <vsnprintf@plt+0x1100>
    670c:	91363000 	add	x0, x0, #0xd8c
    6710:	94000988 	bl	8d30 <pthread_mutex_destroy@plt>
    6714:	90000020 	adrp	x0, a000 <vsnprintf@plt+0x1100>
    6718:	9136d000 	add	x0, x0, #0xdb4
    671c:	94000985 	bl	8d30 <pthread_mutex_destroy@plt>
    6720:	90000020 	adrp	x0, a000 <vsnprintf@plt+0x1100>
    6724:	91377000 	add	x0, x0, #0xddc
    6728:	94000982 	bl	8d30 <pthread_mutex_destroy@plt>
    672c:	aa1403e0 	mov	x0, x20
    6730:	94000974 	bl	8d00 <_ZN7android7RefBaseD2Ev@plt>
    6734:	aa1303e0 	mov	x0, x19
    6738:	a9414ff4 	ldp	x20, x19, [sp, #16]
    673c:	a8c27bfd 	ldp	x29, x30, [sp], #32
    6740:	14000948 	b	8c60 <_ZdlPv@plt>
    6744:	6f00e400 	movi	v0.2d, #0x0
    6748:	90000029 	adrp	x9, a000 <vsnprintf@plt+0x1100>
    674c:	b94d0529 	ldr	w9, [x9, #3332]
    6750:	3900811f 	strb	wzr, [x8, #32]
    6754:	ad000100 	stp	q0, q0, [x8]
    6758:	b9002509 	str	w9, [x8, #36]
    675c:	d65f03c0 	ret
    6760:	a9be7bfd 	stp	x29, x30, [sp, #-32]!
    6764:	f9000bf3 	str	x19, [sp, #16]
    6768:	910003fd 	mov	x29, sp
    676c:	b0ffffe9 	adrp	x9, 3000 <__libc_init@plt-0x5c00>
    6770:	fd472520 	ldr	d0, [x9, #3656]
    6774:	aa0003e9 	mov	x9, x0
    6778:	fc008d20 	str	d0, [x9, #8]!
    677c:	f9401020 	ldr	x0, [x1, #32]
    6780:	b4000180 	cbz	x0, 67b0 <__libc_init@plt-0x2450>
    6784:	aa0803f3 	mov	x19, x8
    6788:	f9400008 	ldr	x8, [x0]
    678c:	f9401908 	ldr	x8, [x8, #48]
    6790:	aa0903e1 	mov	x1, x9
    6794:	d63f0100 	blr	x8
    6798:	6f00e400 	movi	v0.2d, #0x0
    679c:	3900827f 	strb	wzr, [x19, #32]
    67a0:	ad000260 	stp	q0, q0, [x19]
    67a4:	f9400bf3 	ldr	x19, [sp, #16]
    67a8:	a8c27bfd 	ldp	x29, x30, [sp], #32
    67ac:	d65f03c0 	ret
    67b0:	94000275 	bl	7184 <__libc_init@plt-0x1a7c>
    67b4:	d10203ff 	sub	sp, sp, #0x80
    67b8:	a9047bfd 	stp	x29, x30, [sp, #64]
    67bc:	f9002bf7 	str	x23, [sp, #80]
    67c0:	a90657f6 	stp	x22, x21, [sp, #96]
    67c4:	a9074ff4 	stp	x20, x19, [sp, #112]
    67c8:	910103fd 	add	x29, sp, #0x40
    67cc:	aa0203f4 	mov	x20, x2
    67d0:	d53bd057 	mrs	x23, tpidr_el0
    67d4:	f94016e9 	ldr	x9, [x23, #40]
    67d8:	f81f83a9 	stur	x9, [x29, #-8]
    67dc:	b9400809 	ldr	w9, [x0, #8]
    67e0:	aa0803f3 	mov	x19, x8
    67e4:	6b01013f 	cmp	w9, w1
    67e8:	5400012c 	b.gt	680c <__libc_init@plt-0x23f4>
    67ec:	2a0103e4 	mov	w4, w1
    67f0:	b9400c08 	ldr	w8, [x0, #12]
    67f4:	6b01011f 	cmp	w8, w1
    67f8:	540000ad 	b.le	680c <__libc_init@plt-0x23f4>
    67fc:	7100789f 	cmp	w4, #0x1e
    6800:	540002ca 	b.ge	6858 <__libc_init@plt-0x23a8>  // b.tcont
    6804:	aa1f03e8 	mov	x8, xzr
    6808:	14000053 	b	6954 <__libc_init@plt-0x22ac>
    680c:	f9400294 	ldr	x20, [x20]
    6810:	b4001234 	cbz	x20, 6a54 <__libc_init@plt-0x21ac>
    6814:	6f00e400 	movi	v0.2d, #0x0
    6818:	f9001bff 	str	xzr, [sp, #48]
    681c:	ad0083e0 	stp	q0, q0, [sp, #16]
    6820:	b0ffffe1 	adrp	x1, 3000 <__libc_init@plt-0x5c00>
    6824:	912f0421 	add	x1, x1, #0xbc1
    6828:	910003e0 	mov	x0, sp
    682c:	94000975 	bl	8e00 <_ZN7android8hardware11hidl_stringC1EPKc@plt>
    6830:	f9400288 	ldr	x8, [x20]
    6834:	f9403909 	ldr	x9, [x8, #112]
    6838:	910043e8 	add	x8, sp, #0x10
    683c:	910003e2 	mov	x2, sp
    6840:	aa1403e0 	mov	x0, x20
    6844:	128002a1 	mov	w1, #0xffffffea            	// #-22
    6848:	d63f0120 	blr	x9
    684c:	910003e0 	mov	x0, sp
    6850:	94000970 	bl	8e10 <_ZN7android8hardware11hidl_stringD1Ev@plt>
    6854:	14000072 	b	6a1c <__libc_init@plt-0x21e4>
    6858:	7100a09f 	cmp	w4, #0x28
    685c:	5400006a 	b.ge	6868 <__libc_init@plt-0x2398>  // b.tcont
    6860:	52800028 	mov	w8, #0x1                   	// #1
    6864:	1400003c 	b	6954 <__libc_init@plt-0x22ac>
    6868:	7100c09f 	cmp	w4, #0x30
    686c:	5400006a 	b.ge	6878 <__libc_init@plt-0x2388>  // b.tcont
    6870:	52800048 	mov	w8, #0x2                   	// #2
    6874:	14000038 	b	6954 <__libc_init@plt-0x22ac>
    6878:	7100f49f 	cmp	w4, #0x3d
    687c:	5400006a 	b.ge	6888 <__libc_init@plt-0x2378>  // b.tcont
    6880:	52800068 	mov	w8, #0x3                   	// #3
    6884:	14000034 	b	6954 <__libc_init@plt-0x22ac>
    6888:	71011c9f 	cmp	w4, #0x47
    688c:	5400006a 	b.ge	6898 <__libc_init@plt-0x2368>  // b.tcont
    6890:	52800088 	mov	w8, #0x4                   	// #4
    6894:	14000030 	b	6954 <__libc_init@plt-0x22ac>
    6898:	7101549f 	cmp	w4, #0x55
    689c:	5400006a 	b.ge	68a8 <__libc_init@plt-0x2358>  // b.tcont
    68a0:	528000a8 	mov	w8, #0x5                   	// #5
    68a4:	1400002c 	b	6954 <__libc_init@plt-0x22ac>
    68a8:	7101c49f 	cmp	w4, #0x71
    68ac:	5400006a 	b.ge	68b8 <__libc_init@plt-0x2348>  // b.tcont
    68b0:	528000c8 	mov	w8, #0x6                   	// #6
    68b4:	14000028 	b	6954 <__libc_init@plt-0x22ac>
    68b8:	7101e89f 	cmp	w4, #0x7a
    68bc:	5400006a 	b.ge	68c8 <__libc_init@plt-0x2338>  // b.tcont
    68c0:	528000e8 	mov	w8, #0x7                   	// #7
    68c4:	14000024 	b	6954 <__libc_init@plt-0x22ac>
    68c8:	7102389f 	cmp	w4, #0x8e
    68cc:	5400006a 	b.ge	68d8 <__libc_init@plt-0x2328>  // b.tcont
    68d0:	52800108 	mov	w8, #0x8                   	// #8
    68d4:	14000020 	b	6954 <__libc_init@plt-0x22ac>
    68d8:	7102a89f 	cmp	w4, #0xaa
    68dc:	5400006a 	b.ge	68e8 <__libc_init@plt-0x2318>  // b.tcont
    68e0:	52800128 	mov	w8, #0x9                   	// #9
    68e4:	1400001c 	b	6954 <__libc_init@plt-0x22ac>
    68e8:	7103549f 	cmp	w4, #0xd5
    68ec:	5400006a 	b.ge	68f8 <__libc_init@plt-0x2308>  // b.tcont
    68f0:	52800148 	mov	w8, #0xa                   	// #10
    68f4:	14000018 	b	6954 <__libc_init@plt-0x22ac>
    68f8:	7103d09f 	cmp	w4, #0xf4
    68fc:	5400006a 	b.ge	6908 <__libc_init@plt-0x22f8>  // b.tcont
    6900:	52800168 	mov	w8, #0xb                   	// #11
    6904:	14000014 	b	6954 <__libc_init@plt-0x22ac>
    6908:	7104709f 	cmp	w4, #0x11c
    690c:	5400006a 	b.ge	6918 <__libc_init@plt-0x22e8>  // b.tcont
    6910:	52800188 	mov	w8, #0xc                   	// #12
    6914:	14000010 	b	6954 <__libc_init@plt-0x22ac>
    6918:	7105549f 	cmp	w4, #0x155
    691c:	5400006a 	b.ge	6928 <__libc_init@plt-0x22d8>  // b.tcont
    6920:	528001a8 	mov	w8, #0xd                   	// #13
    6924:	1400000c 	b	6954 <__libc_init@plt-0x22ac>
    6928:	7106ac9f 	cmp	w4, #0x1ab
    692c:	5400006a 	b.ge	6938 <__libc_init@plt-0x22c8>  // b.tcont
    6930:	528001c8 	mov	w8, #0xe                   	// #14
    6934:	14000008 	b	6954 <__libc_init@plt-0x22ac>
    6938:	7108e49f 	cmp	w4, #0x239
    693c:	5400006a 	b.ge	6948 <__libc_init@plt-0x22b8>  // b.tcont
    6940:	528001e8 	mov	w8, #0xf                   	// #15
    6944:	14000004 	b	6954 <__libc_init@plt-0x22ac>
    6948:	710d589f 	cmp	w4, #0x356
    694c:	540009ea 	b.ge	6a88 <__libc_init@plt-0x2178>  // b.tcont
    6950:	52800208 	mov	w8, #0x10                  	// #16
    6954:	b0ffffe9 	adrp	x9, 3000 <__libc_init@plt-0x5c00>
    6958:	91398129 	add	x9, x9, #0xe60
    695c:	b8687935 	ldr	w21, [x9, x8, lsl #2]
    6960:	937e7ea8 	sbfiz	x8, x21, #2, #32
    6964:	b0ffffe9 	adrp	x9, 3000 <__libc_init@plt-0x5c00>
    6968:	913a9129 	add	x9, x9, #0xea4
    696c:	b0ffffea 	adrp	x10, 3000 <__libc_init@plt-0x5c00>
    6970:	913ba14a 	add	x10, x10, #0xee8
    6974:	b8686929 	ldr	w9, [x9, x8]
    6978:	b8686948 	ldr	w8, [x10, x8]
    697c:	11000529 	add	w9, w9, #0x1
    6980:	11000508 	add	w8, w8, #0x1
    6984:	1b097d08 	mul	w8, w8, w9
    6988:	1e220100 	scvtf	s0, w8
    698c:	52a87008 	mov	w8, #0x43800000            	// #1132462080
    6990:	1e270101 	fmov	s1, w8
    6994:	1e210800 	fmul	s0, s0, s1
    6998:	52980008 	mov	w8, #0xc000                	// #49152
    699c:	72a8db48 	movk	w8, #0x46da, lsl #16
    69a0:	1e270101 	fmov	s1, w8
    69a4:	1e201820 	fdiv	s0, s1, s0
    69a8:	52a88008 	mov	w8, #0x44000000            	// #1140850688
    69ac:	1e270101 	fmov	s1, w8
    69b0:	1e201820 	fdiv	s0, s1, s0
    69b4:	52a8bf48 	mov	w8, #0x45fa0000            	// #1174011904
    69b8:	1e270101 	fmov	s1, w8
    69bc:	1e201820 	fdiv	s0, s1, s0
    69c0:	1e380016 	fcvtzs	w22, s0
    69c4:	b0ffffe1 	adrp	x1, 3000 <__libc_init@plt-0x5c00>
    69c8:	912e0421 	add	x1, x1, #0xb81
    69cc:	b0ffffe2 	adrp	x2, 3000 <__libc_init@plt-0x5c00>
    69d0:	91238c42 	add	x2, x2, #0x8e3
    69d4:	b0ffffe3 	adrp	x3, 3000 <__libc_init@plt-0x5c00>
    69d8:	9133dc63 	add	x3, x3, #0xcf7
    69dc:	52800080 	mov	w0, #0x4                   	// #4
    69e0:	2a1603e5 	mov	w5, w22
    69e4:	2a1503e6 	mov	w6, w21
    69e8:	940008a2 	bl	8c70 <__android_log_print@plt>
    69ec:	2a1503e0 	mov	w0, w21
    69f0:	9400034a 	bl	7718 <__libc_init@plt-0x14e8>
    69f4:	f9400280 	ldr	x0, [x20]
    69f8:	b40002e0 	cbz	x0, 6a54 <__libc_init@plt-0x21ac>
    69fc:	6f00e400 	movi	v0.2d, #0x0
    6a00:	f9001bff 	str	xzr, [sp, #48]
    6a04:	ad0083e0 	stp	q0, q0, [sp, #16]
    6a08:	f9400008 	ldr	x8, [x0]
    6a0c:	f9403509 	ldr	x9, [x8, #104]
    6a10:	910043e8 	add	x8, sp, #0x10
    6a14:	2a1603e1 	mov	w1, w22
    6a18:	d63f0120 	blr	x9
    6a1c:	b94013e8 	ldr	w8, [sp, #16]
    6a20:	52800029 	mov	w9, #0x1                   	// #1
    6a24:	3900c3e9 	strb	w9, [sp, #48]
    6a28:	34000128 	cbz	w8, 6a4c <__libc_init@plt-0x21b4>
    6a2c:	b0ffffe1 	adrp	x1, 3000 <__libc_init@plt-0x5c00>
    6a30:	912e0421 	add	x1, x1, #0xb81
    6a34:	b0ffffe2 	adrp	x2, 3000 <__libc_init@plt-0x5c00>
    6a38:	91389042 	add	x2, x2, #0xe24
    6a3c:	b0ffffe3 	adrp	x3, 3000 <__libc_init@plt-0x5c00>
    6a40:	9133dc63 	add	x3, x3, #0xcf7
    6a44:	52800080 	mov	w0, #0x4                   	// #4
    6a48:	9400088a 	bl	8c70 <__android_log_print@plt>
    6a4c:	910043e0 	add	x0, sp, #0x10
    6a50:	940008c8 	bl	8d70 <_ZN7android8hardware7details13return_statusD2Ev@plt>
    6a54:	6f00e400 	movi	v0.2d, #0x0
    6a58:	3900827f 	strb	wzr, [x19, #32]
    6a5c:	ad000260 	stp	q0, q0, [x19]
    6a60:	f94016e8 	ldr	x8, [x23, #40]
    6a64:	f85f83a9 	ldur	x9, [x29, #-8]
    6a68:	eb09011f 	cmp	x8, x9
    6a6c:	54000121 	b.ne	6a90 <__libc_init@plt-0x2170>  // b.any
    6a70:	a9474ff4 	ldp	x20, x19, [sp, #112]
    6a74:	a94657f6 	ldp	x22, x21, [sp, #96]
    6a78:	f9402bf7 	ldr	x23, [sp, #80]
    6a7c:	a9447bfd 	ldp	x29, x30, [sp, #64]
    6a80:	910203ff 	add	sp, sp, #0x80
    6a84:	d65f03c0 	ret
    6a88:	2a1f03f5 	mov	w21, wzr
    6a8c:	17ffffb5 	b	6960 <__libc_init@plt-0x22a0>
    6a90:	94000898 	bl	8cf0 <__stack_chk_fail@plt>
    6a94:	d101c3ff 	sub	sp, sp, #0x70
    6a98:	a9037bfd 	stp	x29, x30, [sp, #48]
    6a9c:	f90023f7 	str	x23, [sp, #64]
    6aa0:	a90557f6 	stp	x22, x21, [sp, #80]
    6aa4:	a9064ff4 	stp	x20, x19, [sp, #96]
    6aa8:	9100c3fd 	add	x29, sp, #0x30
    6aac:	d53bd056 	mrs	x22, tpidr_el0
    6ab0:	f94016c9 	ldr	x9, [x22, #40]
    6ab4:	90000037 	adrp	x23, a000 <vsnprintf@plt+0x1100>
    6ab8:	f81f83a9 	stur	x9, [x29, #-8]
    6abc:	b94d0af5 	ldr	w21, [x23, #3336]
    6ac0:	aa0803f3 	mov	x19, x8
    6ac4:	71000abf 	cmp	w21, #0x2
    6ac8:	54000660 	b.eq	6b94 <__libc_init@plt-0x206c>  // b.none
    6acc:	aa0103f4 	mov	x20, x1
    6ad0:	710006bf 	cmp	w21, #0x1
    6ad4:	54000061 	b.ne	6ae0 <__libc_init@plt-0x2120>  // b.any
    6ad8:	9400003d 	bl	6bcc <__libc_init@plt-0x2034>
    6adc:	b94d0af5 	ldr	w21, [x23, #3336]
    6ae0:	90000037 	adrp	x23, a000 <vsnprintf@plt+0x1100>
    6ae4:	913422f7 	add	x23, x23, #0xd08
    6ae8:	f9401ee0 	ldr	x0, [x23, #56]
    6aec:	94000895 	bl	8d40 <pthread_mutex_lock@plt>
    6af0:	52800048 	mov	w8, #0x2                   	// #2
    6af4:	f9401ee0 	ldr	x0, [x23, #56]
    6af8:	b90002e8 	str	w8, [x23]
    6afc:	94000895 	bl	8d50 <pthread_mutex_unlock@plt>
    6b00:	b94002e5 	ldr	w5, [x23]
    6b04:	b0ffffe1 	adrp	x1, 3000 <__libc_init@plt-0x5c00>
    6b08:	912e0421 	add	x1, x1, #0xb81
    6b0c:	b0ffffe2 	adrp	x2, 3000 <__libc_init@plt-0x5c00>
    6b10:	91323042 	add	x2, x2, #0xc8c
    6b14:	b0ffffe3 	adrp	x3, 3000 <__libc_init@plt-0x5c00>
    6b18:	912bb463 	add	x3, x3, #0xaed
    6b1c:	52800080 	mov	w0, #0x4                   	// #4
    6b20:	2a1503e4 	mov	w4, w21
    6b24:	94000853 	bl	8c70 <__android_log_print@plt>
    6b28:	6f00e400 	movi	v0.2d, #0x0
    6b2c:	ad0003e0 	stp	q0, q0, [sp]
    6b30:	390083ff 	strb	wzr, [sp, #32]
    6b34:	910003e0 	mov	x0, sp
    6b38:	9400088e 	bl	8d70 <_ZN7android8hardware7details13return_statusD2Ev@plt>
    6b3c:	f9400ef5 	ldr	x21, [x23, #24]
    6b40:	f9400294 	ldr	x20, [x20]
    6b44:	b40000f4 	cbz	x20, 6b60 <__libc_init@plt-0x20a0>
    6b48:	f9400288 	ldr	x8, [x20]
    6b4c:	f85e8108 	ldur	x8, [x8, #-24]
    6b50:	8b080280 	add	x0, x20, x8
    6b54:	90000021 	adrp	x1, a000 <vsnprintf@plt+0x1100>
    6b58:	91348021 	add	x1, x1, #0xd20
    6b5c:	94000839 	bl	8c40 <_ZNK7android7RefBase9incStrongEPKv@plt>
    6b60:	b40000f5 	cbz	x21, 6b7c <__libc_init@plt-0x2084>
    6b64:	f94002a8 	ldr	x8, [x21]
    6b68:	f85e8108 	ldur	x8, [x8, #-24]
    6b6c:	8b0802a0 	add	x0, x21, x8
    6b70:	90000021 	adrp	x1, a000 <vsnprintf@plt+0x1100>
    6b74:	91348021 	add	x1, x1, #0xd20
    6b78:	9400085a 	bl	8ce0 <_ZNK7android7RefBase9decStrongEPKv@plt>
    6b7c:	90000037 	adrp	x23, a000 <vsnprintf@plt+0x1100>
    6b80:	f94692e8 	ldr	x8, [x23, #3360]
    6b84:	eb0802bf 	cmp	x21, x8
    6b88:	54000040 	b.eq	6b90 <__libc_init@plt-0x2070>  // b.none
    6b8c:	94000889 	bl	8db0 <_ZN7android14sp_report_raceEv@plt>
    6b90:	f90692f4 	str	x20, [x23, #3360]
    6b94:	6f00e400 	movi	v0.2d, #0x0
    6b98:	3900827f 	strb	wzr, [x19, #32]
    6b9c:	ad000260 	stp	q0, q0, [x19]
    6ba0:	f94016c8 	ldr	x8, [x22, #40]
    6ba4:	f85f83a9 	ldur	x9, [x29, #-8]
    6ba8:	eb09011f 	cmp	x8, x9
    6bac:	540000e1 	b.ne	6bc8 <__libc_init@plt-0x2038>  // b.any
    6bb0:	a9464ff4 	ldp	x20, x19, [sp, #96]
    6bb4:	a94557f6 	ldp	x22, x21, [sp, #80]
    6bb8:	f94023f7 	ldr	x23, [sp, #64]
    6bbc:	a9437bfd 	ldp	x29, x30, [sp, #48]
    6bc0:	9101c3ff 	add	sp, sp, #0x70
    6bc4:	d65f03c0 	ret
    6bc8:	9400084a 	bl	8cf0 <__stack_chk_fail@plt>
    6bcc:	d10283ff 	sub	sp, sp, #0xa0
    6bd0:	a9067bfd 	stp	x29, x30, [sp, #96]
    6bd4:	a9075ff8 	stp	x24, x23, [sp, #112]
    6bd8:	a90857f6 	stp	x22, x21, [sp, #128]
    6bdc:	a9094ff4 	stp	x20, x19, [sp, #144]
    6be0:	910183fd 	add	x29, sp, #0x60
    6be4:	d53bd054 	mrs	x20, tpidr_el0
    6be8:	f9401688 	ldr	x8, [x20, #40]
    6bec:	90000035 	adrp	x21, a000 <vsnprintf@plt+0x1100>
    6bf0:	913422b5 	add	x21, x21, #0xd08
    6bf4:	f81f83a8 	stur	x8, [x29, #-8]
    6bf8:	b94002b3 	ldr	w19, [x21]
    6bfc:	f9401ea0 	ldr	x0, [x21, #56]
    6c00:	94000850 	bl	8d40 <pthread_mutex_lock@plt>
    6c04:	52800068 	mov	w8, #0x3                   	// #3
    6c08:	f9401ea0 	ldr	x0, [x21, #56]
    6c0c:	b90002a8 	str	w8, [x21]
    6c10:	94000850 	bl	8d50 <pthread_mutex_unlock@plt>
    6c14:	b94002a5 	ldr	w5, [x21]
    6c18:	b0ffffe1 	adrp	x1, 3000 <__libc_init@plt-0x5c00>
    6c1c:	912e0421 	add	x1, x1, #0xb81
    6c20:	b0ffffe2 	adrp	x2, 3000 <__libc_init@plt-0x5c00>
    6c24:	91323042 	add	x2, x2, #0xc8c
    6c28:	b0ffffe3 	adrp	x3, 3000 <__libc_init@plt-0x5c00>
    6c2c:	912bb463 	add	x3, x3, #0xaed
    6c30:	52800080 	mov	w0, #0x4                   	// #4
    6c34:	2a1303e4 	mov	w4, w19
    6c38:	9400080e 	bl	8c70 <__android_log_print@plt>
    6c3c:	6f00e400 	movi	v0.2d, #0x0
    6c40:	ad0183e0 	stp	q0, q0, [sp, #48]
    6c44:	390143ff 	strb	wzr, [sp, #80]
    6c48:	9100c3e0 	add	x0, sp, #0x30
    6c4c:	94000849 	bl	8d70 <_ZN7android8hardware7details13return_statusD2Ev@plt>
    6c50:	90000035 	adrp	x21, a000 <vsnprintf@plt+0x1100>
    6c54:	f946baa8 	ldr	x8, [x21, #3440]
    6c58:	b40005e8 	cbz	x8, 6d14 <__libc_init@plt-0x1eec>
    6c5c:	90000036 	adrp	x22, a000 <vsnprintf@plt+0x1100>
    6c60:	90000037 	adrp	x23, a000 <vsnprintf@plt+0x1100>
    6c64:	913542f7 	add	x23, x23, #0xd50
    6c68:	90000038 	adrp	x24, a000 <vsnprintf@plt+0x1100>
    6c6c:	9135a318 	add	x24, x24, #0xd68
    6c70:	14000005 	b	6c84 <__libc_init@plt-0x1f7c>
    6c74:	f9469ac0 	ldr	x0, [x22, #3376]
    6c78:	94000836 	bl	8d50 <pthread_mutex_unlock@plt>
    6c7c:	f946baa8 	ldr	x8, [x21, #3440]
    6c80:	b40004a8 	cbz	x8, 6d14 <__libc_init@plt-0x1eec>
    6c84:	f9469ac0 	ldr	x0, [x22, #3376]
    6c88:	9400082e 	bl	8d40 <pthread_mutex_lock@plt>
    6c8c:	f9400ee9 	ldr	x9, [x23, #24]
    6c90:	f94002e8 	ldr	x8, [x23]
    6c94:	d346fd2a 	lsr	x10, x9, #6
    6c98:	927dd94a 	and	x10, x10, #0x3fffffffffffff8
    6c9c:	f86a690a 	ldr	x10, [x8, x10]
    6ca0:	9240212b 	and	x11, x9, #0x1ff
    6ca4:	f86b7953 	ldr	x19, [x10, x11, lsl #3]
    6ca8:	b4000193 	cbz	x19, 6cd8 <__libc_init@plt-0x1f28>
    6cac:	aa1303e1 	mov	x1, x19
    6cb0:	f8408c28 	ldr	x8, [x1, #8]!
    6cb4:	b40000a8 	cbz	x8, 6cc8 <__libc_init@plt-0x1f38>
    6cb8:	f9400109 	ldr	x9, [x8]
    6cbc:	f85e8129 	ldur	x9, [x9, #-24]
    6cc0:	8b090100 	add	x0, x8, x9
    6cc4:	94000807 	bl	8ce0 <_ZNK7android7RefBase9decStrongEPKv@plt>
    6cc8:	aa1303e0 	mov	x0, x19
    6ccc:	940007e5 	bl	8c60 <_ZdlPv@plt>
    6cd0:	f94002e8 	ldr	x8, [x23]
    6cd4:	f9400ee9 	ldr	x9, [x23, #24]
    6cd8:	f940070a 	ldr	x10, [x24, #8]
    6cdc:	d100054a 	sub	x10, x10, #0x1
    6ce0:	91000529 	add	x9, x9, #0x1
    6ce4:	f110013f 	cmp	x9, #0x400
    6ce8:	a9002b09 	stp	x9, x10, [x24]
    6cec:	54fffc43 	b.cc	6c74 <__libc_init@plt-0x1f8c>  // b.lo, b.ul, b.last
    6cf0:	f9400100 	ldr	x0, [x8]
    6cf4:	940007db 	bl	8c60 <_ZdlPv@plt>
    6cf8:	f94002e8 	ldr	x8, [x23]
    6cfc:	f9400ee9 	ldr	x9, [x23, #24]
    6d00:	91002108 	add	x8, x8, #0x8
    6d04:	d1080129 	sub	x9, x9, #0x200
    6d08:	f90002e8 	str	x8, [x23]
    6d0c:	f9000ee9 	str	x9, [x23, #24]
    6d10:	17ffffd9 	b	6c74 <__libc_init@plt-0x1f8c>
    6d14:	910023e8 	add	x8, sp, #0x8
    6d18:	2a1f03e0 	mov	w0, wzr
    6d1c:	940000d4 	bl	706c <__libc_init@plt-0x1b94>
    6d20:	910023e0 	add	x0, sp, #0x8
    6d24:	94000813 	bl	8d70 <_ZN7android8hardware7details13return_statusD2Ev@plt>
    6d28:	94000285 	bl	773c <__libc_init@plt-0x14c4>
    6d2c:	f9401688 	ldr	x8, [x20, #40]
    6d30:	f85f83a9 	ldur	x9, [x29, #-8]
    6d34:	eb09011f 	cmp	x8, x9
    6d38:	540000e1 	b.ne	6d54 <__libc_init@plt-0x1eac>  // b.any
    6d3c:	a9494ff4 	ldp	x20, x19, [sp, #144]
    6d40:	a94857f6 	ldp	x22, x21, [sp, #128]
    6d44:	a9475ff8 	ldp	x24, x23, [sp, #112]
    6d48:	a9467bfd 	ldp	x29, x30, [sp, #96]
    6d4c:	910283ff 	add	sp, sp, #0xa0
    6d50:	d65f03c0 	ret
    6d54:	940007e7 	bl	8cf0 <__stack_chk_fail@plt>
    6d58:	a9bc7bfd 	stp	x29, x30, [sp, #-64]!
    6d5c:	a9015ff8 	stp	x24, x23, [sp, #16]
    6d60:	a90257f6 	stp	x22, x21, [sp, #32]
    6d64:	a9034ff4 	stp	x20, x19, [sp, #48]
    6d68:	910003fd 	mov	x29, sp
    6d6c:	90000029 	adrp	x9, a000 <vsnprintf@plt+0x1100>
    6d70:	b94d0929 	ldr	w9, [x9, #3336]
    6d74:	aa0803f3 	mov	x19, x8
    6d78:	7100093f 	cmp	w9, #0x2
    6d7c:	54000b40 	b.eq	6ee4 <__libc_init@plt-0x1d1c>  // b.none
    6d80:	2a0103f8 	mov	w24, w1
    6d84:	7100083f 	cmp	w1, #0x2
    6d88:	5400090b 	b.lt	6ea8 <__libc_init@plt-0x1d58>  // b.tstop
    6d8c:	2a0203f7 	mov	w23, w2
    6d90:	13001c48 	sxtb	w8, w2
    6d94:	7100111f 	cmp	w8, #0x4
    6d98:	5400088a 	b.ge	6ea8 <__libc_init@plt-0x1d58>  // b.tcont
    6d9c:	aa0303f6 	mov	x22, x3
    6da0:	52800200 	mov	w0, #0x10                  	// #16
    6da4:	9400079f 	bl	8c20 <_Znwm@plt>
    6da8:	aa0003f4 	mov	x20, x0
    6dac:	aa0003f5 	mov	x21, x0
    6db0:	f8008ebf 	str	xzr, [x21, #8]!
    6db4:	b9000018 	str	w24, [x0]
    6db8:	39001017 	strb	w23, [x0, #4]
    6dbc:	f94002b8 	ldr	x24, [x21]
    6dc0:	f94002d7 	ldr	x23, [x22]
    6dc4:	b40000d7 	cbz	x23, 6ddc <__libc_init@plt-0x1e24>
    6dc8:	f94002e8 	ldr	x8, [x23]
    6dcc:	f85e8108 	ldur	x8, [x8, #-24]
    6dd0:	8b0802e0 	add	x0, x23, x8
    6dd4:	aa1503e1 	mov	x1, x21
    6dd8:	9400079a 	bl	8c40 <_ZNK7android7RefBase9incStrongEPKv@plt>
    6ddc:	b40000d8 	cbz	x24, 6df4 <__libc_init@plt-0x1e0c>
    6de0:	f9400308 	ldr	x8, [x24]
    6de4:	f85e8108 	ldur	x8, [x8, #-24]
    6de8:	8b080300 	add	x0, x24, x8
    6dec:	aa1503e1 	mov	x1, x21
    6df0:	940007bc 	bl	8ce0 <_ZNK7android7RefBase9decStrongEPKv@plt>
    6df4:	f94002a8 	ldr	x8, [x21]
    6df8:	eb08031f 	cmp	x24, x8
    6dfc:	54000040 	b.eq	6e04 <__libc_init@plt-0x1dfc>  // b.none
    6e00:	940007ec 	bl	8db0 <_ZN7android14sp_report_raceEv@plt>
    6e04:	90000036 	adrp	x22, a000 <vsnprintf@plt+0x1100>
    6e08:	f946bac8 	ldr	x8, [x22, #3440]
    6e0c:	f1003d1f 	cmp	x8, #0xf
    6e10:	f90002b7 	str	x23, [x21]
    6e14:	54000588 	b.hi	6ec4 <__libc_init@plt-0x1d3c>  // b.pmore
    6e18:	90000028 	adrp	x8, a000 <vsnprintf@plt+0x1100>
    6e1c:	f9469900 	ldr	x0, [x8, #3376]
    6e20:	940007c8 	bl	8d40 <pthread_mutex_lock@plt>
    6e24:	90000029 	adrp	x9, a000 <vsnprintf@plt+0x1100>
    6e28:	91354129 	add	x9, x9, #0xd50
    6e2c:	a9402928 	ldp	x8, x10, [x9]
    6e30:	a941a52b 	ldp	x11, x9, [x9, #24]
    6e34:	eb08014a 	subs	x10, x10, x8
    6e38:	d37ae54a 	lsl	x10, x10, #6
    6e3c:	d100054a 	sub	x10, x10, #0x1
    6e40:	9a8a03ea 	csel	x10, xzr, x10, eq	// eq = none
    6e44:	8b0b0129 	add	x9, x9, x11
    6e48:	eb09015f 	cmp	x10, x9
    6e4c:	54000101 	b.ne	6e6c <__libc_init@plt-0x1d94>  // b.any
    6e50:	90000035 	adrp	x21, a000 <vsnprintf@plt+0x1100>
    6e54:	913522b5 	add	x21, x21, #0xd48
    6e58:	aa1503e0 	mov	x0, x21
    6e5c:	940000cd 	bl	7190 <__libc_init@plt-0x1a70>
    6e60:	a94226aa 	ldp	x10, x9, [x21, #32]
    6e64:	f94006a8 	ldr	x8, [x21, #8]
    6e68:	8b090149 	add	x9, x10, x9
    6e6c:	d346fd2a 	lsr	x10, x9, #6
    6e70:	927dd94a 	and	x10, x10, #0x3fffffffffffff8
    6e74:	f86a6908 	ldr	x8, [x8, x10]
    6e78:	92402129 	and	x9, x9, #0x1ff
    6e7c:	f8297914 	str	x20, [x8, x9, lsl #3]
    6e80:	f946bac8 	ldr	x8, [x22, #3440]
    6e84:	90000034 	adrp	x20, a000 <vsnprintf@plt+0x1100>
    6e88:	9134a294 	add	x20, x20, #0xd28
    6e8c:	91000508 	add	x8, x8, #0x1
    6e90:	f9400680 	ldr	x0, [x20, #8]
    6e94:	f906bac8 	str	x8, [x22, #3440]
    6e98:	940007ae 	bl	8d50 <pthread_mutex_unlock@plt>
    6e9c:	f9400280 	ldr	x0, [x20]
    6ea0:	940007e0 	bl	8e20 <sem_post@plt>
    6ea4:	14000010 	b	6ee4 <__libc_init@plt-0x1d1c>
    6ea8:	b0ffffe1 	adrp	x1, 3000 <__libc_init@plt-0x5c00>
    6eac:	912e0421 	add	x1, x1, #0xb81
    6eb0:	b0ffffe2 	adrp	x2, 3000 <__libc_init@plt-0x5c00>
    6eb4:	91241842 	add	x2, x2, #0x906
    6eb8:	528000a0 	mov	w0, #0x5                   	// #5
    6ebc:	9400076d 	bl	8c70 <__android_log_print@plt>
    6ec0:	14000009 	b	6ee4 <__libc_init@plt-0x1d1c>
    6ec4:	b0ffffe1 	adrp	x1, 3000 <__libc_init@plt-0x5c00>
    6ec8:	912e0421 	add	x1, x1, #0xb81
    6ecc:	b0ffffe2 	adrp	x2, 3000 <__libc_init@plt-0x5c00>
    6ed0:	91229842 	add	x2, x2, #0x8a6
    6ed4:	b0ffffe3 	adrp	x3, 3000 <__libc_init@plt-0x5c00>
    6ed8:	9129d063 	add	x3, x3, #0xa74
    6edc:	528000a0 	mov	w0, #0x5                   	// #5
    6ee0:	94000764 	bl	8c70 <__android_log_print@plt>
    6ee4:	6f00e400 	movi	v0.2d, #0x0
    6ee8:	3900827f 	strb	wzr, [x19, #32]
    6eec:	ad000260 	stp	q0, q0, [x19]
    6ef0:	a9434ff4 	ldp	x20, x19, [sp, #48]
    6ef4:	a94257f6 	ldp	x22, x21, [sp, #32]
    6ef8:	a9415ff8 	ldp	x24, x23, [sp, #16]
    6efc:	a8c47bfd 	ldp	x29, x30, [sp], #64
    6f00:	d65f03c0 	ret
    6f04:	d10283ff 	sub	sp, sp, #0xa0
    6f08:	a9067bfd 	stp	x29, x30, [sp, #96]
    6f0c:	f9003bf7 	str	x23, [sp, #112]
    6f10:	a90857f6 	stp	x22, x21, [sp, #128]
    6f14:	a9094ff4 	stp	x20, x19, [sp, #144]
    6f18:	910183fd 	add	x29, sp, #0x60
    6f1c:	d53bd056 	mrs	x22, tpidr_el0
    6f20:	f94016c9 	ldr	x9, [x22, #40]
    6f24:	90000037 	adrp	x23, a000 <vsnprintf@plt+0x1100>
    6f28:	f81f83a9 	stur	x9, [x29, #-8]
    6f2c:	b94d0af5 	ldr	w21, [x23, #3336]
    6f30:	aa0803f3 	mov	x19, x8
    6f34:	71000abf 	cmp	w21, #0x2
    6f38:	540007e0 	b.eq	7034 <__libc_init@plt-0x1bcc>  // b.none
    6f3c:	aa0103f4 	mov	x20, x1
    6f40:	710006bf 	cmp	w21, #0x1
    6f44:	54000061 	b.ne	6f50 <__libc_init@plt-0x1cb0>  // b.any
    6f48:	97ffff21 	bl	6bcc <__libc_init@plt-0x2034>
    6f4c:	b94d0af5 	ldr	w21, [x23, #3336]
    6f50:	90000037 	adrp	x23, a000 <vsnprintf@plt+0x1100>
    6f54:	913422f7 	add	x23, x23, #0xd08
    6f58:	f9401ee0 	ldr	x0, [x23, #56]
    6f5c:	94000779 	bl	8d40 <pthread_mutex_lock@plt>
    6f60:	f9401ee0 	ldr	x0, [x23, #56]
    6f64:	b90002ff 	str	wzr, [x23]
    6f68:	9400077a 	bl	8d50 <pthread_mutex_unlock@plt>
    6f6c:	b94002e5 	ldr	w5, [x23]
    6f70:	b0ffffe1 	adrp	x1, 3000 <__libc_init@plt-0x5c00>
    6f74:	912e0421 	add	x1, x1, #0xb81
    6f78:	b0ffffe2 	adrp	x2, 3000 <__libc_init@plt-0x5c00>
    6f7c:	91323042 	add	x2, x2, #0xc8c
    6f80:	b0ffffe3 	adrp	x3, 3000 <__libc_init@plt-0x5c00>
    6f84:	912bb463 	add	x3, x3, #0xaed
    6f88:	52800080 	mov	w0, #0x4                   	// #4
    6f8c:	2a1503e4 	mov	w4, w21
    6f90:	94000738 	bl	8c70 <__android_log_print@plt>
    6f94:	6f00e400 	movi	v0.2d, #0x0
    6f98:	ad0183e0 	stp	q0, q0, [sp, #48]
    6f9c:	390143ff 	strb	wzr, [sp, #80]
    6fa0:	9100c3e0 	add	x0, sp, #0x30
    6fa4:	94000773 	bl	8d70 <_ZN7android8hardware7details13return_statusD2Ev@plt>
    6fa8:	f9400288 	ldr	x8, [x20]
    6fac:	b4000448 	cbz	x8, 7034 <__libc_init@plt-0x1bcc>
    6fb0:	90000035 	adrp	x21, a000 <vsnprintf@plt+0x1100>
    6fb4:	b94cfea4 	ldr	w4, [x21, #3324]
    6fb8:	b0ffffe1 	adrp	x1, 3000 <__libc_init@plt-0x5c00>
    6fbc:	912e0421 	add	x1, x1, #0xb81
    6fc0:	b0ffffe2 	adrp	x2, 3000 <__libc_init@plt-0x5c00>
    6fc4:	911b0042 	add	x2, x2, #0x6c0
    6fc8:	b0ffffe3 	adrp	x3, 3000 <__libc_init@plt-0x5c00>
    6fcc:	912d9463 	add	x3, x3, #0xb65
    6fd0:	52800080 	mov	w0, #0x4                   	// #4
    6fd4:	94000727 	bl	8c70 <__android_log_print@plt>
    6fd8:	f90013ff 	str	xzr, [sp, #32]
    6fdc:	6f00e400 	movi	v0.2d, #0x0
    6fe0:	ad0003e0 	stp	q0, q0, [sp]
    6fe4:	f9400280 	ldr	x0, [x20]
    6fe8:	f9400008 	ldr	x8, [x0]
    6fec:	b94cfea1 	ldr	w1, [x21, #3324]
    6ff0:	f9403509 	ldr	x9, [x8, #104]
    6ff4:	910003e8 	mov	x8, sp
    6ff8:	d63f0120 	blr	x9
    6ffc:	b94003e8 	ldr	w8, [sp]
    7000:	52800029 	mov	w9, #0x1                   	// #1
    7004:	390083e9 	strb	w9, [sp, #32]
    7008:	34000128 	cbz	w8, 702c <__libc_init@plt-0x1bd4>
    700c:	90ffffe1 	adrp	x1, 3000 <__libc_init@plt-0x5c00>
    7010:	912e0421 	add	x1, x1, #0xb81
    7014:	90ffffe2 	adrp	x2, 3000 <__libc_init@plt-0x5c00>
    7018:	91389042 	add	x2, x2, #0xe24
    701c:	90ffffe3 	adrp	x3, 3000 <__libc_init@plt-0x5c00>
    7020:	912d9463 	add	x3, x3, #0xb65
    7024:	52800080 	mov	w0, #0x4                   	// #4
    7028:	94000712 	bl	8c70 <__android_log_print@plt>
    702c:	910003e0 	mov	x0, sp
    7030:	94000750 	bl	8d70 <_ZN7android8hardware7details13return_statusD2Ev@plt>
    7034:	6f00e400 	movi	v0.2d, #0x0
    7038:	3900827f 	strb	wzr, [x19, #32]
    703c:	ad000260 	stp	q0, q0, [x19]
    7040:	f94016c8 	ldr	x8, [x22, #40]
    7044:	f85f83a9 	ldur	x9, [x29, #-8]
    7048:	eb09011f 	cmp	x8, x9
    704c:	540000e1 	b.ne	7068 <__libc_init@plt-0x1b98>  // b.any
    7050:	a9494ff4 	ldp	x20, x19, [sp, #144]
    7054:	a94857f6 	ldp	x22, x21, [sp, #128]
    7058:	f9403bf7 	ldr	x23, [sp, #112]
    705c:	a9467bfd 	ldp	x29, x30, [sp, #96]
    7060:	910283ff 	add	sp, sp, #0xa0
    7064:	d65f03c0 	ret
    7068:	94000722 	bl	8cf0 <__stack_chk_fail@plt>
    706c:	a9bc7bfd 	stp	x29, x30, [sp, #-64]!
    7070:	a9015ff8 	stp	x24, x23, [sp, #16]
    7074:	a90257f6 	stp	x22, x21, [sp, #32]
    7078:	a9034ff4 	stp	x20, x19, [sp, #48]
    707c:	910003fd 	mov	x29, sp
    7080:	2a0003f4 	mov	w20, w0
    7084:	aa0803f3 	mov	x19, x8
    7088:	940001b0 	bl	7748 <__libc_init@plt-0x14b8>
    708c:	f0000008 	adrp	x8, a000 <vsnprintf@plt+0x1100>
    7090:	f0000017 	adrp	x23, a000 <vsnprintf@plt+0x1100>
    7094:	b94d1109 	ldr	w9, [x8, #3344]
    7098:	b94e12e8 	ldr	w8, [x23, #3600]
    709c:	6b09001f 	cmp	w0, w9
    70a0:	7a48d008 	ccmp	w0, w8, #0x8, le
    70a4:	540001aa 	b.ge	70d8 <__libc_init@plt-0x1b28>  // b.tcont
    70a8:	90ffffe1 	adrp	x1, 3000 <__libc_init@plt-0x5c00>
    70ac:	912e0421 	add	x1, x1, #0xb81
    70b0:	90ffffe2 	adrp	x2, 3000 <__libc_init@plt-0x5c00>
    70b4:	91361842 	add	x2, x2, #0xd86
    70b8:	90ffffe3 	adrp	x3, 3000 <__libc_init@plt-0x5c00>
    70bc:	912ea463 	add	x3, x3, #0xba9
    70c0:	52800080 	mov	w0, #0x4                   	// #4
    70c4:	940006eb 	bl	8c70 <__android_log_print@plt>
    70c8:	5284e200 	mov	w0, #0x2710                	// #10000
    70cc:	94000711 	bl	8d10 <usleep@plt>
    70d0:	9400019e 	bl	7748 <__libc_init@plt-0x14b8>
    70d4:	b94e12e8 	ldr	w8, [x23, #3600]
    70d8:	2a0003f5 	mov	w21, w0
    70dc:	f0000018 	adrp	x24, a000 <vsnprintf@plt+0x1100>
    70e0:	9133f318 	add	x24, x24, #0xcfc
    70e4:	b9400307 	ldr	w7, [x24]
    70e8:	4b080016 	sub	w22, w0, w8
    70ec:	90ffffe1 	adrp	x1, 3000 <__libc_init@plt-0x5c00>
    70f0:	912e0421 	add	x1, x1, #0xb81
    70f4:	90ffffe2 	adrp	x2, 3000 <__libc_init@plt-0x5c00>
    70f8:	9122f842 	add	x2, x2, #0x8be
    70fc:	90ffffe3 	adrp	x3, 3000 <__libc_init@plt-0x5c00>
    7100:	912ea463 	add	x3, x3, #0xba9
    7104:	52800080 	mov	w0, #0x4                   	// #4
    7108:	2a1403e4 	mov	w4, w20
    710c:	2a1603e5 	mov	w5, w22
    7110:	2a1503e6 	mov	w6, w21
    7114:	940006d7 	bl	8c70 <__android_log_print@plt>
    7118:	f843c300 	ldur	x0, [x24, #60]
    711c:	94000709 	bl	8d40 <pthread_mutex_lock@plt>
    7120:	39406309 	ldrb	w9, [x24, #24]
    7124:	f0000008 	adrp	x8, a000 <vsnprintf@plt+0x1100>
    7128:	340000c9 	cbz	w9, 7140 <__libc_init@plt-0x1ac0>
    712c:	7100053f 	cmp	w9, #0x1
    7130:	540000e1 	b.ne	714c <__libc_init@plt-0x1ab4>  // b.any
    7134:	b94cfd09 	ldr	w9, [x8, #3324]
    7138:	0b160129 	add	w9, w9, w22
    713c:	14000003 	b	7148 <__libc_init@plt-0x1ab8>
    7140:	b94cfd09 	ldr	w9, [x8, #3324]
    7144:	4b160129 	sub	w9, w9, w22
    7148:	b90cfd09 	str	w9, [x8, #3324]
    714c:	f0000008 	adrp	x8, a000 <vsnprintf@plt+0x1100>
    7150:	f9469d00 	ldr	x0, [x8, #3384]
    7154:	940006ff 	bl	8d50 <pthread_mutex_unlock@plt>
    7158:	6f00e400 	movi	v0.2d, #0x0
    715c:	7100029f 	cmp	w20, #0x0
    7160:	1a9503e8 	csel	w8, wzr, w21, eq	// eq = none
    7164:	b90e12e8 	str	w8, [x23, #3600]
    7168:	ad000260 	stp	q0, q0, [x19]
    716c:	3900827f 	strb	wzr, [x19, #32]
    7170:	a9434ff4 	ldp	x20, x19, [sp, #48]
    7174:	a94257f6 	ldp	x22, x21, [sp, #32]
    7178:	a9415ff8 	ldp	x24, x23, [sp, #16]
    717c:	a8c47bfd 	ldp	x29, x30, [sp], #64
    7180:	d65f03c0 	ret
    7184:	a9bf7bfd 	stp	x29, x30, [sp, #-16]!
    7188:	910003fd 	mov	x29, sp
    718c:	94000729 	bl	8e30 <abort@plt>
    7190:	d101c3ff 	sub	sp, sp, #0x70
    7194:	a9047bfd 	stp	x29, x30, [sp, #64]
    7198:	a90557f6 	stp	x22, x21, [sp, #80]
    719c:	a9064ff4 	stp	x20, x19, [sp, #96]
    71a0:	910103fd 	add	x29, sp, #0x40
    71a4:	d53bd055 	mrs	x21, tpidr_el0
    71a8:	f94016a8 	ldr	x8, [x21, #40]
    71ac:	aa0003f3 	mov	x19, x0
    71b0:	f81f83a8 	stur	x8, [x29, #-8]
    71b4:	f9401008 	ldr	x8, [x0, #32]
    71b8:	f1080108 	subs	x8, x8, #0x200
    71bc:	54000263 	b.cc	7208 <__libc_init@plt-0x19f8>  // b.lo, b.ul, b.last
    71c0:	f9001268 	str	x8, [x19, #32]
    71c4:	f9000bff 	str	xzr, [sp, #16]
    71c8:	f9400668 	ldr	x8, [x19, #8]
    71cc:	f8408509 	ldr	x9, [x8], #8
    71d0:	f9000be9 	str	x9, [sp, #16]
    71d4:	f9000668 	str	x8, [x19, #8]
    71d8:	910043e1 	add	x1, sp, #0x10
    71dc:	aa1303e0 	mov	x0, x19
    71e0:	94000056 	bl	7338 <__libc_init@plt-0x18c8>
    71e4:	f94016a8 	ldr	x8, [x21, #40]
    71e8:	f85f83a9 	ldur	x9, [x29, #-8]
    71ec:	eb09011f 	cmp	x8, x9
    71f0:	54000a01 	b.ne	7330 <__libc_init@plt-0x18d0>  // b.any
    71f4:	a9464ff4 	ldp	x20, x19, [sp, #96]
    71f8:	a94557f6 	ldp	x22, x21, [sp, #80]
    71fc:	a9447bfd 	ldp	x29, x30, [sp, #64]
    7200:	9101c3ff 	add	sp, sp, #0x70
    7204:	d65f03c0 	ret
    7208:	a9412a68 	ldp	x8, x10, [x19, #16]
    720c:	a9402e69 	ldp	x9, x11, [x19]
    7210:	cb090149 	sub	x9, x10, x9
    7214:	cb0b010b 	sub	x11, x8, x11
    7218:	9343fd76 	asr	x22, x11, #3
    721c:	eb890edf 	cmp	x22, x9, asr #3
    7220:	54000142 	b.cs	7248 <__libc_init@plt-0x19b8>  // b.hs, b.nlast
    7224:	52820000 	mov	w0, #0x1000                	// #4096
    7228:	eb08015f 	cmp	x10, x8
    722c:	54000761 	b.ne	7318 <__libc_init@plt-0x18e8>  // b.any
    7230:	9400067c 	bl	8c20 <_Znwm@plt>
    7234:	f9000be0 	str	x0, [sp, #16]
    7238:	910043e1 	add	x1, sp, #0x10
    723c:	aa1303e0 	mov	x0, x19
    7240:	940000ad 	bl	74f4 <__libc_init@plt-0x170c>
    7244:	17ffffe0 	b	71c4 <__libc_init@plt-0x1a3c>
    7248:	6f00e400 	movi	v0.2d, #0x0
    724c:	9342fd28 	asr	x8, x9, #2
    7250:	f100013f 	cmp	x9, #0x0
    7254:	91006269 	add	x9, x19, #0x18
    7258:	9a9f1508 	csinc	x8, x8, xzr, ne	// ne = any
    725c:	d37dfd0a 	lsr	x10, x8, #61
    7260:	ad0083e0 	stp	q0, q0, [sp, #16]
    7264:	f9001be9 	str	x9, [sp, #48]
    7268:	b500066a 	cbnz	x10, 7334 <__libc_init@plt-0x18cc>
    726c:	d37df114 	lsl	x20, x8, #3
    7270:	aa1403e0 	mov	x0, x20
    7274:	9400066b 	bl	8c20 <_Znwm@plt>
    7278:	8b160c08 	add	x8, x0, x22, lsl #3
    727c:	8b140009 	add	x9, x0, x20
    7280:	a90123e0 	stp	x0, x8, [sp, #16]
    7284:	a90227e8 	stp	x8, x9, [sp, #32]
    7288:	52820000 	mov	w0, #0x1000                	// #4096
    728c:	94000665 	bl	8c20 <_Znwm@plt>
    7290:	f90007e0 	str	x0, [sp, #8]
    7294:	910043e0 	add	x0, sp, #0x10
    7298:	910023e1 	add	x1, sp, #0x8
    729c:	94000027 	bl	7338 <__libc_init@plt-0x18c8>
    72a0:	a940d268 	ldp	x8, x20, [x19, #8]
    72a4:	eb08029f 	cmp	x20, x8
    72a8:	54000120 	b.eq	72cc <__libc_init@plt-0x1934>  // b.none
    72ac:	d1002294 	sub	x20, x20, #0x8
    72b0:	910043e0 	add	x0, sp, #0x10
    72b4:	aa1403e1 	mov	x1, x20
    72b8:	9400008f 	bl	74f4 <__libc_init@plt-0x170c>
    72bc:	f9400668 	ldr	x8, [x19, #8]
    72c0:	eb08029f 	cmp	x20, x8
    72c4:	54ffff41 	b.ne	72ac <__libc_init@plt-0x1954>  // b.any
    72c8:	f9400a74 	ldr	x20, [x19, #16]
    72cc:	f9400260 	ldr	x0, [x19]
    72d0:	3dc007e0 	ldr	q0, [sp, #16]
    72d4:	a90123e0 	stp	x0, x8, [sp, #16]
    72d8:	3d800260 	str	q0, [x19]
    72dc:	3dc00be0 	ldr	q0, [sp, #32]
    72e0:	f9400e69 	ldr	x9, [x19, #24]
    72e4:	3d800660 	str	q0, [x19, #16]
    72e8:	eb14011f 	cmp	x8, x20
    72ec:	a90227f4 	stp	x20, x9, [sp, #32]
    72f0:	540000e0 	b.eq	730c <__libc_init@plt-0x18f4>  // b.none
    72f4:	cb080288 	sub	x8, x20, x8
    72f8:	d1002108 	sub	x8, x8, #0x8
    72fc:	92800009 	mov	x9, #0xffffffffffffffff    	// #-1
    7300:	ca480d28 	eor	x8, x9, x8, lsr #3
    7304:	8b080e88 	add	x8, x20, x8, lsl #3
    7308:	f90013e8 	str	x8, [sp, #32]
    730c:	b4fff6c0 	cbz	x0, 71e4 <__libc_init@plt-0x1a1c>
    7310:	94000654 	bl	8c60 <_ZdlPv@plt>
    7314:	17ffffb4 	b	71e4 <__libc_init@plt-0x1a1c>
    7318:	94000642 	bl	8c20 <_Znwm@plt>
    731c:	f9000be0 	str	x0, [sp, #16]
    7320:	910043e1 	add	x1, sp, #0x10
    7324:	aa1303e0 	mov	x0, x19
    7328:	94000004 	bl	7338 <__libc_init@plt-0x18c8>
    732c:	17ffffae 	b	71e4 <__libc_init@plt-0x1a1c>
    7330:	94000670 	bl	8cf0 <__stack_chk_fail@plt>
    7334:	940006bf 	bl	8e30 <abort@plt>
    7338:	a9bb7bfd 	stp	x29, x30, [sp, #-80]!
    733c:	f9000bf9 	str	x25, [sp, #16]
    7340:	a9025ff8 	stp	x24, x23, [sp, #32]
    7344:	a90357f6 	stp	x22, x21, [sp, #48]
    7348:	a9044ff4 	stp	x20, x19, [sp, #64]
    734c:	910003fd 	mov	x29, sp
    7350:	aa0003f3 	mov	x19, x0
    7354:	a9412018 	ldp	x24, x8, [x0, #16]
    7358:	aa0103f4 	mov	x20, x1
    735c:	eb08031f 	cmp	x24, x8
    7360:	54000b21 	b.ne	74c4 <__libc_init@plt-0x173c>  // b.any
    7364:	a9405676 	ldp	x22, x21, [x19]
    7368:	eb1602a9 	subs	x9, x21, x22
    736c:	54000289 	b.ls	73bc <__libc_init@plt-0x1844>  // b.plast
    7370:	9343fd28 	asr	x8, x9, #3
    7374:	91000509 	add	x9, x8, #0x1
    7378:	9100090a 	add	x10, x8, #0x2
    737c:	f100013f 	cmp	x9, #0x0
    7380:	9a88b548 	csinc	x8, x10, x8, lt	// lt = tstop
    7384:	9341fd08 	asr	x8, x8, #1
    7388:	cb0803f7 	neg	x23, x8
    738c:	cb080eb6 	sub	x22, x21, x8, lsl #3
    7390:	eb150302 	subs	x2, x24, x21
    7394:	9343fc58 	asr	x24, x2, #3
    7398:	540000a0 	b.eq	73ac <__libc_init@plt-0x1854>  // b.none
    739c:	aa1603e0 	mov	x0, x22
    73a0:	aa1503e1 	mov	x1, x21
    73a4:	940006a7 	bl	8e40 <memmove@plt>
    73a8:	f9400675 	ldr	x21, [x19, #8]
    73ac:	8b180ed8 	add	x24, x22, x24, lsl #3
    73b0:	8b170ea8 	add	x8, x21, x23, lsl #3
    73b4:	a900e268 	stp	x8, x24, [x19, #8]
    73b8:	14000043 	b	74c4 <__libc_init@plt-0x173c>
    73bc:	eb160108 	subs	x8, x8, x22
    73c0:	9342fd08 	asr	x8, x8, #2
    73c4:	9a9f1508 	csinc	x8, x8, xzr, ne	// ne = any
    73c8:	d37dfd09 	lsr	x9, x8, #61
    73cc:	b5000929 	cbnz	x9, 74f0 <__libc_init@plt-0x1710>
    73d0:	d342fd19 	lsr	x25, x8, #2
    73d4:	d37df117 	lsl	x23, x8, #3
    73d8:	aa1703e0 	mov	x0, x23
    73dc:	94000611 	bl	8c20 <_Znwm@plt>
    73e0:	8b190c08 	add	x8, x0, x25, lsl #3
    73e4:	8b170009 	add	x9, x0, x23
    73e8:	eb1802bf 	cmp	x21, x24
    73ec:	540000e0 	b.eq	7408 <__libc_init@plt-0x17f8>  // b.none
    73f0:	cb15030a 	sub	x10, x24, x21
    73f4:	d100214b 	sub	x11, x10, #0x8
    73f8:	f100617f 	cmp	x11, #0x18
    73fc:	540000a2 	b.cs	7410 <__libc_init@plt-0x17f0>  // b.hs, b.nlast
    7400:	aa0803ea 	mov	x10, x8
    7404:	14000023 	b	7490 <__libc_init@plt-0x1770>
    7408:	aa0803ea 	mov	x10, x8
    740c:	14000026 	b	74a4 <__libc_init@plt-0x175c>
    7410:	927df16a 	and	x10, x11, #0xfffffffffffffff8
    7414:	d37df32c 	lsl	x12, x25, #3
    7418:	8b15014d 	add	x13, x10, x21
    741c:	8b0c000e 	add	x14, x0, x12
    7420:	910021ad 	add	x13, x13, #0x8
    7424:	eb0d01df 	cmp	x14, x13
    7428:	540000e2 	b.cs	7444 <__libc_init@plt-0x17bc>  // b.hs, b.nlast
    742c:	8b0a018a 	add	x10, x12, x10
    7430:	8b00014a 	add	x10, x10, x0
    7434:	9100214c 	add	x12, x10, #0x8
    7438:	aa0803ea 	mov	x10, x8
    743c:	eb15019f 	cmp	x12, x21
    7440:	54000288 	b.hi	7490 <__libc_init@plt-0x1770>  // b.pmore
    7444:	d343fd6a 	lsr	x10, x11, #3
    7448:	9100054b 	add	x11, x10, #0x1
    744c:	927eed6c 	and	x12, x11, #0x3ffffffffffffffc
    7450:	d37df18d 	lsl	x13, x12, #3
    7454:	8b0d010a 	add	x10, x8, x13
    7458:	8b190c0e 	add	x14, x0, x25, lsl #3
    745c:	8b0d02ad 	add	x13, x21, x13
    7460:	910041ce 	add	x14, x14, #0x10
    7464:	910042af 	add	x15, x21, #0x10
    7468:	aa0c03f0 	mov	x16, x12
    746c:	ad7f85e0 	ldp	q0, q1, [x15, #-16]
    7470:	ad3f85c0 	stp	q0, q1, [x14, #-16]
    7474:	f1001210 	subs	x16, x16, #0x4
    7478:	910081ce 	add	x14, x14, #0x20
    747c:	910081ef 	add	x15, x15, #0x20
    7480:	54ffff61 	b.ne	746c <__libc_init@plt-0x1794>  // b.any
    7484:	aa0d03f5 	mov	x21, x13
    7488:	eb0c017f 	cmp	x11, x12
    748c:	540000a0 	b.eq	74a0 <__libc_init@plt-0x1760>  // b.none
    7490:	f84086ab 	ldr	x11, [x21], #8
    7494:	f800854b 	str	x11, [x10], #8
    7498:	eb15031f 	cmp	x24, x21
    749c:	54ffffa1 	b.ne	7490 <__libc_init@plt-0x1770>  // b.any
    74a0:	f9400276 	ldr	x22, [x19]
    74a4:	a9002260 	stp	x0, x8, [x19]
    74a8:	a901266a 	stp	x10, x9, [x19, #16]
    74ac:	b40000b6 	cbz	x22, 74c0 <__libc_init@plt-0x1740>
    74b0:	aa1603e0 	mov	x0, x22
    74b4:	940005eb 	bl	8c60 <_ZdlPv@plt>
    74b8:	f9400a78 	ldr	x24, [x19, #16]
    74bc:	14000002 	b	74c4 <__libc_init@plt-0x173c>
    74c0:	aa0a03f8 	mov	x24, x10
    74c4:	f9400288 	ldr	x8, [x20]
    74c8:	f9000308 	str	x8, [x24]
    74cc:	f9400a68 	ldr	x8, [x19, #16]
    74d0:	91002108 	add	x8, x8, #0x8
    74d4:	f9000a68 	str	x8, [x19, #16]
    74d8:	a9444ff4 	ldp	x20, x19, [sp, #64]
    74dc:	a94357f6 	ldp	x22, x21, [sp, #48]
    74e0:	a9425ff8 	ldp	x24, x23, [sp, #32]
    74e4:	f9400bf9 	ldr	x25, [sp, #16]
    74e8:	a8c57bfd 	ldp	x29, x30, [sp], #80
    74ec:	d65f03c0 	ret
    74f0:	94000650 	bl	8e30 <abort@plt>
    74f4:	a9bb7bfd 	stp	x29, x30, [sp, #-80]!
    74f8:	a90167fa 	stp	x26, x25, [sp, #16]
    74fc:	a9025ff8 	stp	x24, x23, [sp, #32]
    7500:	a90357f6 	stp	x22, x21, [sp, #48]
    7504:	a9044ff4 	stp	x20, x19, [sp, #64]
    7508:	910003fd 	mov	x29, sp
    750c:	aa0103f4 	mov	x20, x1
    7510:	aa0003f3 	mov	x19, x0
    7514:	a9406408 	ldp	x8, x25, [x0]
    7518:	aa1903f6 	mov	x22, x25
    751c:	eb08033f 	cmp	x25, x8
    7520:	54000060 	b.eq	752c <__libc_init@plt-0x16d4>  // b.none
    7524:	aa1603f5 	mov	x21, x22
    7528:	14000056 	b	7680 <__libc_init@plt-0x1580>
    752c:	a9412678 	ldp	x24, x9, [x19, #16]
    7530:	eb09031f 	cmp	x24, x9
    7534:	54000262 	b.cs	7580 <__libc_init@plt-0x1680>  // b.hs, b.nlast
    7538:	cb180128 	sub	x8, x9, x24
    753c:	9343fd08 	asr	x8, x8, #3
    7540:	91000509 	add	x9, x8, #0x1
    7544:	9100090a 	add	x10, x8, #0x2
    7548:	f100013f 	cmp	x9, #0x0
    754c:	9a88b548 	csinc	x8, x10, x8, lt	// lt = tstop
    7550:	9341fd17 	asr	x23, x8, #1
    7554:	cb190302 	sub	x2, x24, x25
    7558:	8b170f15 	add	x21, x24, x23, lsl #3
    755c:	b40000c2 	cbz	x2, 7574 <__libc_init@plt-0x168c>
    7560:	cb0202b5 	sub	x21, x21, x2
    7564:	aa1503e0 	mov	x0, x21
    7568:	aa1603e1 	mov	x1, x22
    756c:	94000635 	bl	8e40 <memmove@plt>
    7570:	f9400a78 	ldr	x24, [x19, #16]
    7574:	8b170f08 	add	x8, x24, x23, lsl #3
    7578:	a900a275 	stp	x21, x8, [x19, #8]
    757c:	14000041 	b	7680 <__libc_init@plt-0x1580>
    7580:	eb080128 	subs	x8, x9, x8
    7584:	9342fd08 	asr	x8, x8, #2
    7588:	9a9f1508 	csinc	x8, x8, xzr, ne	// ne = any
    758c:	d37dfd09 	lsr	x9, x8, #61
    7590:	b50008e9 	cbnz	x9, 76ac <__libc_init@plt-0x1554>
    7594:	91000d09 	add	x9, x8, #0x3
    7598:	d342fd3a 	lsr	x26, x9, #2
    759c:	d37df117 	lsl	x23, x8, #3
    75a0:	aa1703e0 	mov	x0, x23
    75a4:	9400059f 	bl	8c20 <_Znwm@plt>
    75a8:	8b1a0c15 	add	x21, x0, x26, lsl #3
    75ac:	8b170008 	add	x8, x0, x23
    75b0:	eb18033f 	cmp	x25, x24
    75b4:	540000e0 	b.eq	75d0 <__libc_init@plt-0x1630>  // b.none
    75b8:	cb190309 	sub	x9, x24, x25
    75bc:	d100212a 	sub	x10, x9, #0x8
    75c0:	f100615f 	cmp	x10, #0x18
    75c4:	540000a2 	b.cs	75d8 <__libc_init@plt-0x1628>  // b.hs, b.nlast
    75c8:	aa1503e9 	mov	x9, x21
    75cc:	14000022 	b	7654 <__libc_init@plt-0x15ac>
    75d0:	aa1503e9 	mov	x9, x21
    75d4:	14000025 	b	7668 <__libc_init@plt-0x1598>
    75d8:	927df149 	and	x9, x10, #0xfffffffffffffff8
    75dc:	d37df34b 	lsl	x11, x26, #3
    75e0:	8b19012c 	add	x12, x9, x25
    75e4:	8b0b000d 	add	x13, x0, x11
    75e8:	9100218c 	add	x12, x12, #0x8
    75ec:	eb0c01bf 	cmp	x13, x12
    75f0:	540000e2 	b.cs	760c <__libc_init@plt-0x15f4>  // b.hs, b.nlast
    75f4:	8b0b0129 	add	x9, x9, x11
    75f8:	8b000129 	add	x9, x9, x0
    75fc:	9100212b 	add	x11, x9, #0x8
    7600:	aa1503e9 	mov	x9, x21
    7604:	eb16017f 	cmp	x11, x22
    7608:	54000268 	b.hi	7654 <__libc_init@plt-0x15ac>  // b.pmore
    760c:	d343fd49 	lsr	x9, x10, #3
    7610:	9100052a 	add	x10, x9, #0x1
    7614:	927eed4b 	and	x11, x10, #0x3ffffffffffffffc
    7618:	d37df16c 	lsl	x12, x11, #3
    761c:	8b0c02a9 	add	x9, x21, x12
    7620:	8b1a0c0d 	add	x13, x0, x26, lsl #3
    7624:	8b0c0336 	add	x22, x25, x12
    7628:	910041ac 	add	x12, x13, #0x10
    762c:	9100432d 	add	x13, x25, #0x10
    7630:	aa0b03ee 	mov	x14, x11
    7634:	ad7f85a0 	ldp	q0, q1, [x13, #-16]
    7638:	ad3f8580 	stp	q0, q1, [x12, #-16]
    763c:	f10011ce 	subs	x14, x14, #0x4
    7640:	9100818c 	add	x12, x12, #0x20
    7644:	910081ad 	add	x13, x13, #0x20
    7648:	54ffff61 	b.ne	7634 <__libc_init@plt-0x15cc>  // b.any
    764c:	eb0b015f 	cmp	x10, x11
    7650:	540000a0 	b.eq	7664 <__libc_init@plt-0x159c>  // b.none
    7654:	f84086ca 	ldr	x10, [x22], #8
    7658:	f800852a 	str	x10, [x9], #8
    765c:	eb16031f 	cmp	x24, x22
    7660:	54ffffa1 	b.ne	7654 <__libc_init@plt-0x15ac>  // b.any
    7664:	f9400276 	ldr	x22, [x19]
    7668:	a9005660 	stp	x0, x21, [x19]
    766c:	a9012269 	stp	x9, x8, [x19, #16]
    7670:	b4000096 	cbz	x22, 7680 <__libc_init@plt-0x1580>
    7674:	aa1603e0 	mov	x0, x22
    7678:	9400057a 	bl	8c60 <_ZdlPv@plt>
    767c:	f9400675 	ldr	x21, [x19, #8]
    7680:	f9400288 	ldr	x8, [x20]
    7684:	f81f82a8 	stur	x8, [x21, #-8]
    7688:	f9400668 	ldr	x8, [x19, #8]
    768c:	d1002108 	sub	x8, x8, #0x8
    7690:	f9000668 	str	x8, [x19, #8]
    7694:	a9444ff4 	ldp	x20, x19, [sp, #64]
    7698:	a94357f6 	ldp	x22, x21, [sp, #48]
    769c:	a9425ff8 	ldp	x24, x23, [sp, #32]
    76a0:	a94167fa 	ldp	x26, x25, [sp, #16]
    76a4:	a8c57bfd 	ldp	x29, x30, [sp], #80
    76a8:	d65f03c0 	ret
    76ac:	940005e1 	bl	8e30 <abort@plt>
    76b0:	a9be7bfd 	stp	x29, x30, [sp, #-32]!
    76b4:	f9000bf3 	str	x19, [sp, #16]
    76b8:	910003fd 	mov	x29, sp
    76bc:	f0000001 	adrp	x1, a000 <vsnprintf@plt+0x1100>
    76c0:	9133e021 	add	x1, x1, #0xcf8
    76c4:	a9027c3f 	stp	xzr, xzr, [x1, #32]
    76c8:	d0ffffe0 	adrp	x0, 5000 <__libc_init@plt-0x3c00>
    76cc:	912c9000 	add	x0, x0, #0xb24
    76d0:	f0000013 	adrp	x19, a000 <vsnprintf@plt+0x1100>
    76d4:	91332273 	add	x19, x19, #0xcc8
    76d8:	aa1303e2 	mov	x2, x19
    76dc:	940005dd 	bl	8e50 <__cxa_atexit@plt>
    76e0:	6f00e400 	movi	v0.2d, #0x0
    76e4:	f0000001 	adrp	x1, a000 <vsnprintf@plt+0x1100>
    76e8:	91352021 	add	x1, x1, #0xd48
    76ec:	d0ffffe0 	adrp	x0, 5000 <__libc_init@plt-0x3c00>
    76f0:	912e0000 	add	x0, x0, #0xb80
    76f4:	aa1303e2 	mov	x2, x19
    76f8:	ad000020 	stp	q0, q0, [x1]
    76fc:	3d800820 	str	q0, [x1, #32]
    7700:	f9400bf3 	ldr	x19, [sp, #16]
    7704:	a8c27bfd 	ldp	x29, x30, [sp], #32
    7708:	140005d2 	b	8e50 <__cxa_atexit@plt>
    770c:	f0000008 	adrp	x8, a000 <vsnprintf@plt+0x1100>
    7710:	f9471501 	ldr	x1, [x8, #3624]
    7714:	d61f0020 	br	x1
    7718:	f0000008 	adrp	x8, a000 <vsnprintf@plt+0x1100>
    771c:	f9471d01 	ldr	x1, [x8, #3640]
    7720:	d61f0020 	br	x1
    7724:	f0000008 	adrp	x8, a000 <vsnprintf@plt+0x1100>
    7728:	f9471901 	ldr	x1, [x8, #3632]
    772c:	d61f0020 	br	x1
    7730:	f0000008 	adrp	x8, a000 <vsnprintf@plt+0x1100>
    7734:	f9472500 	ldr	x0, [x8, #3656]
    7738:	d61f0000 	br	x0
    773c:	f0000008 	adrp	x8, a000 <vsnprintf@plt+0x1100>
    7740:	f9472900 	ldr	x0, [x8, #3664]
    7744:	d61f0000 	br	x0
    7748:	f0000008 	adrp	x8, a000 <vsnprintf@plt+0x1100>
    774c:	f9473100 	ldr	x0, [x8, #3680]
    7750:	d61f0000 	br	x0
    7754:	a9be7bfd 	stp	x29, x30, [sp, #-32]!
    7758:	f9000bf3 	str	x19, [sp, #16]
    775c:	910003fd 	mov	x29, sp
    7760:	f0000008 	adrp	x8, a000 <vsnprintf@plt+0x1100>
    7764:	3979c109 	ldrb	w9, [x8, #3696]
    7768:	360000a9 	tbz	w9, #0, 777c <__libc_init@plt-0x1484>
    776c:	2a1f03e0 	mov	w0, wzr
    7770:	f9400bf3 	ldr	x19, [sp, #16]
    7774:	a8c27bfd 	ldp	x29, x30, [sp], #32
    7778:	d65f03c0 	ret
    777c:	52800029 	mov	w9, #0x1                   	// #1
    7780:	3939c109 	strb	w9, [x8, #3696]
    7784:	f0000013 	adrp	x19, a000 <vsnprintf@plt+0x1100>
    7788:	91386273 	add	x19, x19, #0xe18
    778c:	aa1303e0 	mov	x0, x19
    7790:	9400026e 	bl	8148 <__libc_init@plt-0xab8>
    7794:	f9400260 	ldr	x0, [x19]
    7798:	f9400bf3 	ldr	x19, [sp, #16]
    779c:	a8c27bfd 	ldp	x29, x30, [sp], #32
    77a0:	d61f0000 	br	x0
    77a4:	a9be7bfd 	stp	x29, x30, [sp, #-32]!
    77a8:	a9014ff4 	stp	x20, x19, [sp, #16]
    77ac:	910003fd 	mov	x29, sp
    77b0:	f0000013 	adrp	x19, a000 <vsnprintf@plt+0x1100>
    77b4:	9138a273 	add	x19, x19, #0xe28
    77b8:	f9401668 	ldr	x8, [x19, #40]
    77bc:	d63f0100 	blr	x8
    77c0:	f9400268 	ldr	x8, [x19]
    77c4:	2a1f03e0 	mov	w0, wzr
    77c8:	d63f0100 	blr	x8
    77cc:	f9400668 	ldr	x8, [x19, #8]
    77d0:	52816ae0 	mov	w0, #0xb57                 	// #2903
    77d4:	d63f0100 	blr	x8
    77d8:	f9401268 	ldr	x8, [x19, #32]
    77dc:	d63f0100 	blr	x8
    77e0:	f9401e68 	ldr	x8, [x19, #56]
    77e4:	d63f0100 	blr	x8
    77e8:	f0000014 	adrp	x20, a000 <vsnprintf@plt+0x1100>
    77ec:	712d5c1f 	cmp	w0, #0xb57
    77f0:	540000e0 	b.eq	780c <__libc_init@plt-0x13f4>  // b.none
    77f4:	5284e200 	mov	w0, #0x2710                	// #10000
    77f8:	94000546 	bl	8d10 <usleep@plt>
    77fc:	f9473288 	ldr	x8, [x20, #3680]
    7800:	d63f0100 	blr	x8
    7804:	712d5c1f 	cmp	w0, #0xb57
    7808:	54ffff61 	b.ne	77f4 <__libc_init@plt-0x140c>  // b.any
    780c:	f9401668 	ldr	x8, [x19, #40]
    7810:	d63f0100 	blr	x8
    7814:	f9400268 	ldr	x8, [x19]
    7818:	52800020 	mov	w0, #0x1                   	// #1
    781c:	d63f0100 	blr	x8
    7820:	f9400668 	ldr	x8, [x19, #8]
    7824:	5280b560 	mov	w0, #0x5ab                 	// #1451
    7828:	d63f0100 	blr	x8
    782c:	f9401268 	ldr	x8, [x19, #32]
    7830:	d63f0100 	blr	x8
    7834:	f9401e68 	ldr	x8, [x19, #56]
    7838:	d63f0100 	blr	x8
    783c:	7116ac1f 	cmp	w0, #0x5ab
    7840:	540000a0 	b.eq	7854 <__libc_init@plt-0x13ac>  // b.none
    7844:	5284e200 	mov	w0, #0x2710                	// #10000
    7848:	94000532 	bl	8d10 <usleep@plt>
    784c:	f9473288 	ldr	x8, [x20, #3680]
    7850:	17fffffa 	b	7838 <__libc_init@plt-0x13c8>
    7854:	f0000008 	adrp	x8, a000 <vsnprintf@plt+0x1100>
    7858:	f9472900 	ldr	x0, [x8, #3664]
    785c:	a9414ff4 	ldp	x20, x19, [sp, #16]
    7860:	a8c27bfd 	ldp	x29, x30, [sp], #32
    7864:	d61f0000 	br	x0
    7868:	f0000008 	adrp	x8, a000 <vsnprintf@plt+0x1100>
    786c:	f9471100 	ldr	x0, [x8, #3616]
    7870:	f0000008 	adrp	x8, a000 <vsnprintf@plt+0x1100>
    7874:	3939c11f 	strb	wzr, [x8, #3696]
    7878:	d61f0000 	br	x0
    787c:	d10143ff 	sub	sp, sp, #0x50
    7880:	a9027bfd 	stp	x29, x30, [sp, #32]
    7884:	a90357f6 	stp	x22, x21, [sp, #48]
    7888:	a9044ff4 	stp	x20, x19, [sp, #64]
    788c:	910083fd 	add	x29, sp, #0x20
    7890:	d53bd054 	mrs	x20, tpidr_el0
    7894:	f9401688 	ldr	x8, [x20, #40]
    7898:	6f00e400 	movi	v0.2d, #0x0
    789c:	f81f83a8 	stur	x8, [x29, #-8]
    78a0:	f0000013 	adrp	x19, a000 <vsnprintf@plt+0x1100>
    78a4:	9139d273 	add	x19, x19, #0xe74
    78a8:	b81f43bf 	stur	wzr, [x29, #-12]
    78ac:	b90013ff 	str	wzr, [sp, #16]
    78b0:	390033ff 	strb	wzr, [sp, #12]
    78b4:	390023ff 	strb	wzr, [sp, #8]
    78b8:	ad000260 	stp	q0, q0, [x19]
    78bc:	ad010260 	stp	q0, q0, [x19, #32]
    78c0:	ad020260 	stp	q0, q0, [x19, #64]
    78c4:	ad030260 	stp	q0, q0, [x19, #96]
    78c8:	3c87c260 	stur	q0, [x19, #124]
    78cc:	b40001c0 	cbz	x0, 7904 <__libc_init@plt-0x12fc>
    78d0:	3dc00000 	ldr	q0, [x0]
    78d4:	3d800260 	str	q0, [x19]
    78d8:	ad418001 	ldp	q1, q0, [x0, #48]
    78dc:	ad408803 	ldp	q3, q2, [x0, #16]
    78e0:	ad018261 	stp	q1, q0, [x19, #48]
    78e4:	ad008a63 	stp	q3, q2, [x19, #16]
    78e8:	3cc7c000 	ldur	q0, [x0, #124]
    78ec:	ad430402 	ldp	q2, q1, [x0, #96]
    78f0:	3dc01403 	ldr	q3, [x0, #80]
    78f4:	3c87c260 	stur	q0, [x19, #124]
    78f8:	ad030662 	stp	q2, q1, [x19, #96]
    78fc:	3d801663 	str	q3, [x19, #80]
    7900:	14000016 	b	7958 <__libc_init@plt-0x12a8>
    7904:	90ffffe1 	adrp	x1, 3000 <__libc_init@plt-0x5c00>
    7908:	91371821 	add	x1, x1, #0xdc6
    790c:	90ffffe2 	adrp	x2, 3000 <__libc_init@plt-0x5c00>
    7910:	9132e042 	add	x2, x2, #0xcb8
    7914:	90ffffe3 	adrp	x3, 3000 <__libc_init@plt-0x5c00>
    7918:	9120c063 	add	x3, x3, #0x830
    791c:	528000c0 	mov	w0, #0x6                   	// #6
    7920:	52800984 	mov	w4, #0x4c                  	// #76
    7924:	940004d3 	bl	8c70 <__android_log_print@plt>
    7928:	90ffffe1 	adrp	x1, 3000 <__libc_init@plt-0x5c00>
    792c:	91210821 	add	x1, x1, #0x842
    7930:	aa1303e0 	mov	x0, x19
    7934:	52801002 	mov	w2, #0x80                  	// #128
    7938:	52801003 	mov	w3, #0x80                  	// #128
    793c:	528001e4 	mov	w4, #0xf                   	// #15
    7940:	94000548 	bl	8e60 <__strncpy_chk2@plt>
    7944:	90ffffe8 	adrp	x8, 3000 <__libc_init@plt-0x5c00>
    7948:	52820009 	mov	w9, #0x1000                	// #4096
    794c:	fd472100 	ldr	d0, [x8, #3648]
    7950:	79011269 	strh	w9, [x19, #136]
    7954:	fd004260 	str	d0, [x19, #128]
    7958:	f0000013 	adrp	x19, a000 <vsnprintf@plt+0x1100>
    795c:	b94f0268 	ldr	w8, [x19, #3840]
    7960:	34000288 	cbz	w8, 79b0 <__libc_init@plt-0x1250>
    7964:	90ffffe1 	adrp	x1, 3000 <__libc_init@plt-0x5c00>
    7968:	91371821 	add	x1, x1, #0xdc6
    796c:	90ffffe2 	adrp	x2, 3000 <__libc_init@plt-0x5c00>
    7970:	9121e042 	add	x2, x2, #0x878
    7974:	90ffffe3 	adrp	x3, 3000 <__libc_init@plt-0x5c00>
    7978:	9120c063 	add	x3, x3, #0x830
    797c:	528000c0 	mov	w0, #0x6                   	// #6
    7980:	52800b04 	mov	w4, #0x58                  	// #88
    7984:	940004bb 	bl	8c70 <__android_log_print@plt>
    7988:	12800000 	mov	w0, #0xffffffff            	// #-1
    798c:	f9401688 	ldr	x8, [x20, #40]
    7990:	f85f83a9 	ldur	x9, [x29, #-8]
    7994:	eb09011f 	cmp	x8, x9
    7998:	540013a1 	b.ne	7c0c <__libc_init@plt-0xff4>  // b.any
    799c:	a9444ff4 	ldp	x20, x19, [sp, #64]
    79a0:	a94357f6 	ldp	x22, x21, [sp, #48]
    79a4:	a9427bfd 	ldp	x29, x30, [sp, #32]
    79a8:	910143ff 	add	sp, sp, #0x50
    79ac:	d65f03c0 	ret
    79b0:	f0000000 	adrp	x0, a000 <vsnprintf@plt+0x1100>
    79b4:	9139d000 	add	x0, x0, #0xe74
    79b8:	52800041 	mov	w1, #0x2                   	// #2
    79bc:	9400052d 	bl	8e70 <__open_2@plt>
    79c0:	b90f0260 	str	w0, [x19, #3840]
    79c4:	37f807c0 	tbnz	w0, #31, 7abc <__libc_init@plt-0x1144>
    79c8:	f0000008 	adrp	x8, a000 <vsnprintf@plt+0x1100>
    79cc:	b94ef508 	ldr	w8, [x8, #3828]
    79d0:	528d6035 	mov	w21, #0x6b01                	// #27393
    79d4:	72a80035 	movk	w21, #0x4001, lsl #16
    79d8:	b81f43a8 	stur	w8, [x29, #-12]
    79dc:	d10033a2 	sub	x2, x29, #0xc
    79e0:	528d6021 	mov	w1, #0x6b01                	// #27393
    79e4:	72a80021 	movk	w1, #0x4001, lsl #16
    79e8:	94000526 	bl	8e80 <ioctl@plt>
    79ec:	37f80800 	tbnz	w0, #31, 7aec <__libc_init@plt-0x1114>
    79f0:	b94f0260 	ldr	w0, [x19, #3840]
    79f4:	528d6036 	mov	w22, #0x6b01                	// #27393
    79f8:	72b00036 	movk	w22, #0x8001, lsl #16
    79fc:	d10033a2 	sub	x2, x29, #0xc
    7a00:	528d6021 	mov	w1, #0x6b01                	// #27393
    7a04:	72b00021 	movk	w1, #0x8001, lsl #16
    7a08:	9400051e 	bl	8e80 <ioctl@plt>
    7a0c:	37f80820 	tbnz	w0, #31, 7b10 <__libc_init@plt-0x10f0>
    7a10:	f0000008 	adrp	x8, a000 <vsnprintf@plt+0x1100>
    7a14:	397bf108 	ldrb	w8, [x8, #3836]
    7a18:	b94f0260 	ldr	w0, [x19, #3840]
    7a1c:	110006a1 	add	w1, w21, #0x1
    7a20:	390033e8 	strb	w8, [sp, #12]
    7a24:	910033e2 	add	x2, sp, #0xc
    7a28:	94000516 	bl	8e80 <ioctl@plt>
    7a2c:	37f80840 	tbnz	w0, #31, 7b34 <__libc_init@plt-0x10cc>
    7a30:	b94f0260 	ldr	w0, [x19, #3840]
    7a34:	110006c1 	add	w1, w22, #0x1
    7a38:	910033e2 	add	x2, sp, #0xc
    7a3c:	94000511 	bl	8e80 <ioctl@plt>
    7a40:	37f808c0 	tbnz	w0, #31, 7b58 <__libc_init@plt-0x10a8>
    7a44:	f0000008 	adrp	x8, a000 <vsnprintf@plt+0x1100>
    7a48:	397bf508 	ldrb	w8, [x8, #3837]
    7a4c:	b94f0260 	ldr	w0, [x19, #3840]
    7a50:	11000aa1 	add	w1, w21, #0x2
    7a54:	390023e8 	strb	w8, [sp, #8]
    7a58:	910023e2 	add	x2, sp, #0x8
    7a5c:	94000509 	bl	8e80 <ioctl@plt>
    7a60:	37f808e0 	tbnz	w0, #31, 7b7c <__libc_init@plt-0x1084>
    7a64:	b94f0260 	ldr	w0, [x19, #3840]
    7a68:	11000ac1 	add	w1, w22, #0x2
    7a6c:	910023e2 	add	x2, sp, #0x8
    7a70:	94000504 	bl	8e80 <ioctl@plt>
    7a74:	37f80960 	tbnz	w0, #31, 7ba0 <__libc_init@plt-0x1060>
    7a78:	f0000008 	adrp	x8, a000 <vsnprintf@plt+0x1100>
    7a7c:	b94ef908 	ldr	w8, [x8, #3832]
    7a80:	b94f0260 	ldr	w0, [x19, #3840]
    7a84:	b90013e8 	str	w8, [sp, #16]
    7a88:	910043e2 	add	x2, sp, #0x10
    7a8c:	528d6081 	mov	w1, #0x6b04                	// #27396
    7a90:	72a80081 	movk	w1, #0x4004, lsl #16
    7a94:	940004fb 	bl	8e80 <ioctl@plt>
    7a98:	37f80960 	tbnz	w0, #31, 7bc4 <__libc_init@plt-0x103c>
    7a9c:	b94f0260 	ldr	w0, [x19, #3840]
    7aa0:	910043e2 	add	x2, sp, #0x10
    7aa4:	528d6081 	mov	w1, #0x6b04                	// #27396
    7aa8:	72b00081 	movk	w1, #0x8004, lsl #16
    7aac:	940004f5 	bl	8e80 <ioctl@plt>
    7ab0:	37f809c0 	tbnz	w0, #31, 7be8 <__libc_init@plt-0x1018>
    7ab4:	2a1f03e0 	mov	w0, wzr
    7ab8:	17ffffb5 	b	798c <__libc_init@plt-0x1274>
    7abc:	90ffffe1 	adrp	x1, 3000 <__libc_init@plt-0x5c00>
    7ac0:	91371821 	add	x1, x1, #0xdc6
    7ac4:	90ffffe2 	adrp	x2, 3000 <__libc_init@plt-0x5c00>
    7ac8:	9125cc42 	add	x2, x2, #0x973
    7acc:	90ffffe3 	adrp	x3, 3000 <__libc_init@plt-0x5c00>
    7ad0:	9120c063 	add	x3, x3, #0x830
    7ad4:	f0000005 	adrp	x5, a000 <vsnprintf@plt+0x1100>
    7ad8:	9139d0a5 	add	x5, x5, #0xe74
    7adc:	528000c0 	mov	w0, #0x6                   	// #6
    7ae0:	52800bc4 	mov	w4, #0x5e                  	// #94
    7ae4:	94000463 	bl	8c70 <__android_log_print@plt>
    7ae8:	17ffffa8 	b	7988 <__libc_init@plt-0x1278>
    7aec:	90ffffe1 	adrp	x1, 3000 <__libc_init@plt-0x5c00>
    7af0:	91371821 	add	x1, x1, #0xdc6
    7af4:	90ffffe2 	adrp	x2, 3000 <__libc_init@plt-0x5c00>
    7af8:	91367442 	add	x2, x2, #0xd9d
    7afc:	90ffffe3 	adrp	x3, 3000 <__libc_init@plt-0x5c00>
    7b00:	9120c063 	add	x3, x3, #0x830
    7b04:	528000c0 	mov	w0, #0x6                   	// #6
    7b08:	52800da4 	mov	w4, #0x6d                  	// #109
    7b0c:	17ffff9e 	b	7984 <__libc_init@plt-0x127c>
    7b10:	90ffffe1 	adrp	x1, 3000 <__libc_init@plt-0x5c00>
    7b14:	91371821 	add	x1, x1, #0xdc6
    7b18:	90ffffe2 	adrp	x2, 3000 <__libc_init@plt-0x5c00>
    7b1c:	91367442 	add	x2, x2, #0xd9d
    7b20:	90ffffe3 	adrp	x3, 3000 <__libc_init@plt-0x5c00>
    7b24:	9120c063 	add	x3, x3, #0x830
    7b28:	528000c0 	mov	w0, #0x6                   	// #6
    7b2c:	52800e24 	mov	w4, #0x71                  	// #113
    7b30:	17ffff95 	b	7984 <__libc_init@plt-0x127c>
    7b34:	90ffffe1 	adrp	x1, 3000 <__libc_init@plt-0x5c00>
    7b38:	91371821 	add	x1, x1, #0xdc6
    7b3c:	90ffffe2 	adrp	x2, 3000 <__libc_init@plt-0x5c00>
    7b40:	912ff842 	add	x2, x2, #0xbfe
    7b44:	90ffffe3 	adrp	x3, 3000 <__libc_init@plt-0x5c00>
    7b48:	9120c063 	add	x3, x3, #0x830
    7b4c:	528000c0 	mov	w0, #0x6                   	// #6
    7b50:	52800f44 	mov	w4, #0x7a                  	// #122
    7b54:	17ffff8c 	b	7984 <__libc_init@plt-0x127c>
    7b58:	90ffffe1 	adrp	x1, 3000 <__libc_init@plt-0x5c00>
    7b5c:	91371821 	add	x1, x1, #0xdc6
    7b60:	90ffffe2 	adrp	x2, 3000 <__libc_init@plt-0x5c00>
    7b64:	91266042 	add	x2, x2, #0x998
    7b68:	90ffffe3 	adrp	x3, 3000 <__libc_init@plt-0x5c00>
    7b6c:	9120c063 	add	x3, x3, #0x830
    7b70:	528000c0 	mov	w0, #0x6                   	// #6
    7b74:	52800fc4 	mov	w4, #0x7e                  	// #126
    7b78:	17ffff83 	b	7984 <__libc_init@plt-0x127c>
    7b7c:	90ffffe1 	adrp	x1, 3000 <__libc_init@plt-0x5c00>
    7b80:	91371821 	add	x1, x1, #0xdc6
    7b84:	90ffffe2 	adrp	x2, 3000 <__libc_init@plt-0x5c00>
    7b88:	91266042 	add	x2, x2, #0x998
    7b8c:	90ffffe3 	adrp	x3, 3000 <__libc_init@plt-0x5c00>
    7b90:	9120c063 	add	x3, x3, #0x830
    7b94:	528000c0 	mov	w0, #0x6                   	// #6
    7b98:	528010e4 	mov	w4, #0x87                  	// #135
    7b9c:	17ffff7a 	b	7984 <__libc_init@plt-0x127c>
    7ba0:	90ffffe1 	adrp	x1, 3000 <__libc_init@plt-0x5c00>
    7ba4:	91371821 	add	x1, x1, #0xdc6
    7ba8:	90ffffe2 	adrp	x2, 3000 <__libc_init@plt-0x5c00>
    7bac:	912c0442 	add	x2, x2, #0xb01
    7bb0:	90ffffe3 	adrp	x3, 3000 <__libc_init@plt-0x5c00>
    7bb4:	9120c063 	add	x3, x3, #0x830
    7bb8:	528000c0 	mov	w0, #0x6                   	// #6
    7bbc:	52801164 	mov	w4, #0x8b                  	// #139
    7bc0:	17ffff71 	b	7984 <__libc_init@plt-0x127c>
    7bc4:	90ffffe1 	adrp	x1, 3000 <__libc_init@plt-0x5c00>
    7bc8:	91371821 	add	x1, x1, #0xdc6
    7bcc:	90ffffe2 	adrp	x2, 3000 <__libc_init@plt-0x5c00>
    7bd0:	91266042 	add	x2, x2, #0x998
    7bd4:	90ffffe3 	adrp	x3, 3000 <__libc_init@plt-0x5c00>
    7bd8:	9120c063 	add	x3, x3, #0x830
    7bdc:	528000c0 	mov	w0, #0x6                   	// #6
    7be0:	52801284 	mov	w4, #0x94                  	// #148
    7be4:	17ffff68 	b	7984 <__libc_init@plt-0x127c>
    7be8:	90ffffe1 	adrp	x1, 3000 <__libc_init@plt-0x5c00>
    7bec:	91371821 	add	x1, x1, #0xdc6
    7bf0:	90ffffe2 	adrp	x2, 3000 <__libc_init@plt-0x5c00>
    7bf4:	912c0442 	add	x2, x2, #0xb01
    7bf8:	90ffffe3 	adrp	x3, 3000 <__libc_init@plt-0x5c00>
    7bfc:	9120c063 	add	x3, x3, #0x830
    7c00:	528000c0 	mov	w0, #0x6                   	// #6
    7c04:	52801304 	mov	w4, #0x98                  	// #152
    7c08:	17ffff5f 	b	7984 <__libc_init@plt-0x127c>
    7c0c:	94000439 	bl	8cf0 <__stack_chk_fail@plt>
    7c10:	a9be7bfd 	stp	x29, x30, [sp, #-32]!
    7c14:	f9000bf3 	str	x19, [sp, #16]
    7c18:	910003fd 	mov	x29, sp
    7c1c:	f0000013 	adrp	x19, a000 <vsnprintf@plt+0x1100>
    7c20:	b94f0260 	ldr	w0, [x19, #3840]
    7c24:	340000a0 	cbz	w0, 7c38 <__libc_init@plt-0xfc8>
    7c28:	9400049a 	bl	8e90 <close@plt>
    7c2c:	2a1f03e0 	mov	w0, wzr
    7c30:	b90f027f 	str	wzr, [x19, #3840]
    7c34:	1400000b 	b	7c60 <__libc_init@plt-0xfa0>
    7c38:	90ffffe1 	adrp	x1, 3000 <__libc_init@plt-0x5c00>
    7c3c:	91371821 	add	x1, x1, #0xdc6
    7c40:	90ffffe2 	adrp	x2, 3000 <__libc_init@plt-0x5c00>
    7c44:	911e8842 	add	x2, x2, #0x7a2
    7c48:	90ffffe3 	adrp	x3, 3000 <__libc_init@plt-0x5c00>
    7c4c:	911cc863 	add	x3, x3, #0x732
    7c50:	528000c0 	mov	w0, #0x6                   	// #6
    7c54:	52801684 	mov	w4, #0xb4                  	// #180
    7c58:	94000406 	bl	8c70 <__android_log_print@plt>
    7c5c:	12800000 	mov	w0, #0xffffffff            	// #-1
    7c60:	f9400bf3 	ldr	x19, [sp, #16]
    7c64:	a8c27bfd 	ldp	x29, x30, [sp], #32
    7c68:	d65f03c0 	ret
    7c6c:	d10103ff 	sub	sp, sp, #0x40
    7c70:	a9017bfd 	stp	x29, x30, [sp, #16]
    7c74:	a90257f6 	stp	x22, x21, [sp, #32]
    7c78:	a9034ff4 	stp	x20, x19, [sp, #48]
    7c7c:	910043fd 	add	x29, sp, #0x10
    7c80:	2a0003f4 	mov	w20, w0
    7c84:	d53bd056 	mrs	x22, tpidr_el0
    7c88:	f94016c8 	ldr	x8, [x22, #40]
    7c8c:	f0000009 	adrp	x9, a000 <vsnprintf@plt+0x1100>
    7c90:	f90007e8 	str	x8, [sp, #8]
    7c94:	b94f0120 	ldr	w0, [x9, #3840]
    7c98:	39001bff 	strb	wzr, [sp, #6]
    7c9c:	79000bff 	strh	wzr, [sp, #4]
    7ca0:	340002e0 	cbz	w0, 7cfc <__libc_init@plt-0xf04>
    7ca4:	2a0103f5 	mov	w21, w1
    7ca8:	79000bff 	strh	wzr, [sp, #4]
    7cac:	39001bff 	strb	wzr, [sp, #6]
    7cb0:	390017f4 	strb	w20, [sp, #5]
    7cb4:	390013e1 	strb	w1, [sp, #4]
    7cb8:	910013e1 	add	x1, sp, #0x4
    7cbc:	52800042 	mov	w2, #0x2                   	// #2
    7cc0:	94000478 	bl	8ea0 <write@plt>
    7cc4:	aa0003f3 	mov	x19, x0
    7cc8:	36f802f3 	tbz	w19, #31, 7d24 <__libc_init@plt-0xedc>
    7ccc:	12001ea6 	and	w6, w21, #0xff
    7cd0:	12001e85 	and	w5, w20, #0xff
    7cd4:	90ffffe1 	adrp	x1, 3000 <__libc_init@plt-0x5c00>
    7cd8:	91371821 	add	x1, x1, #0xdc6
    7cdc:	90ffffe2 	adrp	x2, 3000 <__libc_init@plt-0x5c00>
    7ce0:	9130ec42 	add	x2, x2, #0xc3b
    7ce4:	90ffffe3 	adrp	x3, 3000 <__libc_init@plt-0x5c00>
    7ce8:	911ba463 	add	x3, x3, #0x6e9
    7cec:	528000c0 	mov	w0, #0x6                   	// #6
    7cf0:	52801b24 	mov	w4, #0xd9                  	// #217
    7cf4:	940003df 	bl	8c70 <__android_log_print@plt>
    7cf8:	1400000b 	b	7d24 <__libc_init@plt-0xedc>
    7cfc:	90ffffe1 	adrp	x1, 3000 <__libc_init@plt-0x5c00>
    7d00:	91371821 	add	x1, x1, #0xdc6
    7d04:	90ffffe2 	adrp	x2, 3000 <__libc_init@plt-0x5c00>
    7d08:	911e8842 	add	x2, x2, #0x7a2
    7d0c:	90ffffe3 	adrp	x3, 3000 <__libc_init@plt-0x5c00>
    7d10:	911ba463 	add	x3, x3, #0x6e9
    7d14:	528000c0 	mov	w0, #0x6                   	// #6
    7d18:	52801a24 	mov	w4, #0xd1                  	// #209
    7d1c:	940003d5 	bl	8c70 <__android_log_print@plt>
    7d20:	12800013 	mov	w19, #0xffffffff            	// #-1
    7d24:	f94016c8 	ldr	x8, [x22, #40]
    7d28:	f94007e9 	ldr	x9, [sp, #8]
    7d2c:	eb09011f 	cmp	x8, x9
    7d30:	540000e1 	b.ne	7d4c <__libc_init@plt-0xeb4>  // b.any
    7d34:	2a1303e0 	mov	w0, w19
    7d38:	a9434ff4 	ldp	x20, x19, [sp, #48]
    7d3c:	a94257f6 	ldp	x22, x21, [sp, #32]
    7d40:	a9417bfd 	ldp	x29, x30, [sp, #16]
    7d44:	910103ff 	add	sp, sp, #0x40
    7d48:	d65f03c0 	ret
    7d4c:	940003e9 	bl	8cf0 <__stack_chk_fail@plt>
    7d50:	d101c3ff 	sub	sp, sp, #0x70
    7d54:	a9047bfd 	stp	x29, x30, [sp, #64]
    7d58:	a90557f6 	stp	x22, x21, [sp, #80]
    7d5c:	a9064ff4 	stp	x20, x19, [sp, #96]
    7d60:	910103fd 	add	x29, sp, #0x40
    7d64:	2a0003f3 	mov	w19, w0
    7d68:	d53bd056 	mrs	x22, tpidr_el0
    7d6c:	f94016c8 	ldr	x8, [x22, #40]
    7d70:	f0000009 	adrp	x9, a000 <vsnprintf@plt+0x1100>
    7d74:	f81f83a8 	stur	x8, [x29, #-8]
    7d78:	b94f0120 	ldr	w0, [x9, #3840]
    7d7c:	79001bff 	strh	wzr, [sp, #12]
    7d80:	790013ff 	strh	wzr, [sp, #8]
    7d84:	34000400 	cbz	w0, 7e04 <__libc_init@plt-0xdfc>
    7d88:	aa0103f4 	mov	x20, x1
    7d8c:	b40004e1 	cbz	x1, 7e28 <__libc_init@plt-0xdd8>
    7d90:	6f00e400 	movi	v0.2d, #0x0
    7d94:	79001bff 	strh	wzr, [sp, #12]
    7d98:	790013ff 	strh	wzr, [sp, #8]
    7d9c:	910033e8 	add	x8, sp, #0xc
    7da0:	910023e9 	add	x9, sp, #0x8
    7da4:	ad0083e0 	stp	q0, q0, [sp, #16]
    7da8:	5280004a 	mov	w10, #0x2                   	// #2
    7dac:	a90127e8 	stp	x8, x9, [sp, #16]
    7db0:	b90023ea 	str	w10, [sp, #32]
    7db4:	390037f3 	strb	w19, [sp, #13]
    7db8:	910043e2 	add	x2, sp, #0x10
    7dbc:	528d6001 	mov	w1, #0x6b00                	// #27392
    7dc0:	72a80401 	movk	w1, #0x4020, lsl #16
    7dc4:	9400042f 	bl	8e80 <ioctl@plt>
    7dc8:	394023e8 	ldrb	w8, [sp, #8]
    7dcc:	2a0003f5 	mov	w21, w0
    7dd0:	39000288 	strb	w8, [x20]
    7dd4:	36f803e0 	tbz	w0, #31, 7e50 <__libc_init@plt-0xdb0>
    7dd8:	12001e65 	and	w5, w19, #0xff
    7ddc:	90ffffe1 	adrp	x1, 3000 <__libc_init@plt-0x5c00>
    7de0:	91371821 	add	x1, x1, #0xdc6
    7de4:	90ffffe2 	adrp	x2, 3000 <__libc_init@plt-0x5c00>
    7de8:	91247c42 	add	x2, x2, #0x91f
    7dec:	90ffffe3 	adrp	x3, 3000 <__libc_init@plt-0x5c00>
    7df0:	911f4063 	add	x3, x3, #0x7d0
    7df4:	528000c0 	mov	w0, #0x6                   	// #6
    7df8:	52802324 	mov	w4, #0x119                 	// #281
    7dfc:	9400039d 	bl	8c70 <__android_log_print@plt>
    7e00:	14000014 	b	7e50 <__libc_init@plt-0xdb0>
    7e04:	90ffffe1 	adrp	x1, 3000 <__libc_init@plt-0x5c00>
    7e08:	91371821 	add	x1, x1, #0xdc6
    7e0c:	90ffffe2 	adrp	x2, 3000 <__libc_init@plt-0x5c00>
    7e10:	911e8842 	add	x2, x2, #0x7a2
    7e14:	90ffffe3 	adrp	x3, 3000 <__libc_init@plt-0x5c00>
    7e18:	911f4063 	add	x3, x3, #0x7d0
    7e1c:	528000c0 	mov	w0, #0x6                   	// #6
    7e20:	52801ee4 	mov	w4, #0xf7                  	// #247
    7e24:	14000009 	b	7e48 <__libc_init@plt-0xdb8>
    7e28:	90ffffe1 	adrp	x1, 3000 <__libc_init@plt-0x5c00>
    7e2c:	91371821 	add	x1, x1, #0xdc6
    7e30:	90ffffe2 	adrp	x2, 3000 <__libc_init@plt-0x5c00>
    7e34:	912af842 	add	x2, x2, #0xabe
    7e38:	90ffffe3 	adrp	x3, 3000 <__libc_init@plt-0x5c00>
    7e3c:	911f4063 	add	x3, x3, #0x7d0
    7e40:	528000c0 	mov	w0, #0x6                   	// #6
    7e44:	52801f84 	mov	w4, #0xfc                  	// #252
    7e48:	9400038a 	bl	8c70 <__android_log_print@plt>
    7e4c:	12800015 	mov	w21, #0xffffffff            	// #-1
    7e50:	f94016c8 	ldr	x8, [x22, #40]
    7e54:	f85f83a9 	ldur	x9, [x29, #-8]
    7e58:	eb09011f 	cmp	x8, x9
    7e5c:	540000e1 	b.ne	7e78 <__libc_init@plt-0xd88>  // b.any
    7e60:	2a1503e0 	mov	w0, w21
    7e64:	a9464ff4 	ldp	x20, x19, [sp, #96]
    7e68:	a94557f6 	ldp	x22, x21, [sp, #80]
    7e6c:	a9447bfd 	ldp	x29, x30, [sp, #64]
    7e70:	9101c3ff 	add	sp, sp, #0x70
    7e74:	d65f03c0 	ret
    7e78:	9400039e 	bl	8cf0 <__stack_chk_fail@plt>
    7e7c:	a9bd7bfd 	stp	x29, x30, [sp, #-48]!
    7e80:	a90157f6 	stp	x22, x21, [sp, #16]
    7e84:	a9024ff4 	stp	x20, x19, [sp, #32]
    7e88:	910003fd 	mov	x29, sp
    7e8c:	2a0103f3 	mov	w19, w1
    7e90:	2a0003f5 	mov	w21, w0
    7e94:	12003c36 	and	w22, w1, #0xffff
    7e98:	52801080 	mov	w0, #0x84                  	// #132
    7e9c:	528000e1 	mov	w1, #0x7                   	// #7
    7ea0:	97ffff73 	bl	7c6c <__libc_init@plt-0xf94>
    7ea4:	2a0003f4 	mov	w20, w0
    7ea8:	f0000008 	adrp	x8, a000 <vsnprintf@plt+0x1100>
    7eac:	795e0908 	ldrh	w8, [x8, #3844]
    7eb0:	1ac80ac9 	udiv	w9, w22, w8
    7eb4:	1b08d929 	msub	w9, w9, w8, w22
    7eb8:	f000000a 	adrp	x10, a000 <vsnprintf@plt+0x1100>
    7ebc:	4b090108 	sub	w8, w8, w9
    7ec0:	0b13010b 	add	w11, w8, w19
    7ec4:	12003d6c 	and	w12, w11, #0xffff
    7ec8:	397c2148 	ldrb	w8, [x10, #3848]
    7ecc:	710ffd9f 	cmp	w12, #0x3ff
    7ed0:	4b09026a 	sub	w10, w19, w9
    7ed4:	1a8b814a 	csel	w10, w10, w11, hi	// hi = pmore
    7ed8:	7100013f 	cmp	w9, #0x0
    7edc:	1a8a0273 	csel	w19, w19, w10, eq	// eq = none
    7ee0:	7100091f 	cmp	w8, #0x2
    7ee4:	540001e0 	b.eq	7f20 <__libc_init@plt-0xce0>  // b.none
    7ee8:	7100051f 	cmp	w8, #0x1
    7eec:	54000661 	b.ne	7fb8 <__libc_init@plt-0xc48>  // b.any
    7ef0:	53083eb6 	ubfx	w22, w21, #8, #8
    7ef4:	52801160 	mov	w0, #0x8b                  	// #139
    7ef8:	2a1503e1 	mov	w1, w21
    7efc:	97ffff5c 	bl	7c6c <__libc_init@plt-0xf94>
    7f00:	2a140014 	orr	w20, w0, w20
    7f04:	52801180 	mov	w0, #0x8c                  	// #140
    7f08:	2a1603e1 	mov	w1, w22
    7f0c:	97ffff58 	bl	7c6c <__libc_init@plt-0xf94>
    7f10:	53047e68 	lsr	w8, w19, #4
    7f14:	2a000295 	orr	w21, w20, w0
    7f18:	121c1d14 	and	w20, w8, #0xff0
    7f1c:	1400001f 	b	7f98 <__libc_init@plt-0xc68>
    7f20:	12003ea8 	and	w8, w21, #0xffff
    7f24:	72003e7f 	tst	w19, #0xffff
    7f28:	54000200 	b.eq	7f68 <__libc_init@plt-0xc98>  // b.none
    7f2c:	5283ffe9 	mov	w9, #0x1fff                	// #8191
    7f30:	4b080121 	sub	w1, w9, w8
    7f34:	53087c35 	lsr	w21, w1, #8
    7f38:	52801160 	mov	w0, #0x8b                  	// #139
    7f3c:	97ffff4c 	bl	7c6c <__libc_init@plt-0xf94>
    7f40:	2a140014 	orr	w20, w0, w20
    7f44:	52801180 	mov	w0, #0x8c                  	// #140
    7f48:	2a1503e1 	mov	w1, w21
    7f4c:	97ffff48 	bl	7c6c <__libc_init@plt-0xf94>
    7f50:	52808008 	mov	w8, #0x400                 	// #1024
    7f54:	2a000295 	orr	w21, w20, w0
    7f58:	4b332113 	sub	w19, w8, w19, uxth
    7f5c:	53047e68 	lsr	w8, w19, #4
    7f60:	121c5d14 	and	w20, w8, #0xffffff0
    7f64:	1400000d 	b	7f98 <__libc_init@plt-0xc68>
    7f68:	52840009 	mov	w9, #0x2000                	// #8192
    7f6c:	4b080121 	sub	w1, w9, w8
    7f70:	53087c33 	lsr	w19, w1, #8
    7f74:	52801160 	mov	w0, #0x8b                  	// #139
    7f78:	97ffff3d 	bl	7c6c <__libc_init@plt-0xf94>
    7f7c:	2a140015 	orr	w21, w0, w20
    7f80:	52801180 	mov	w0, #0x8c                  	// #140
    7f84:	2a1303e1 	mov	w1, w19
    7f88:	97ffff39 	bl	7c6c <__libc_init@plt-0xf94>
    7f8c:	2a1f03f3 	mov	w19, wzr
    7f90:	2a1f03f4 	mov	w20, wzr
    7f94:	2a0002b5 	orr	w21, w21, w0
    7f98:	52801140 	mov	w0, #0x8a                  	// #138
    7f9c:	2a1303e1 	mov	w1, w19
    7fa0:	97ffff33 	bl	7c6c <__libc_init@plt-0xf94>
    7fa4:	2a0002b3 	orr	w19, w21, w0
    7fa8:	528011e0 	mov	w0, #0x8f                  	// #143
    7fac:	2a1403e1 	mov	w1, w20
    7fb0:	97ffff2f 	bl	7c6c <__libc_init@plt-0xf94>
    7fb4:	2a000274 	orr	w20, w19, w0
    7fb8:	2a1403e0 	mov	w0, w20
    7fbc:	a9424ff4 	ldp	x20, x19, [sp, #32]
    7fc0:	a94157f6 	ldp	x22, x21, [sp, #16]
    7fc4:	a8c37bfd 	ldp	x29, x30, [sp], #48
    7fc8:	d65f03c0 	ret
    7fcc:	a9bd7bfd 	stp	x29, x30, [sp, #-48]!
    7fd0:	a90157f6 	stp	x22, x21, [sp, #16]
    7fd4:	a9024ff4 	stp	x20, x19, [sp, #32]
    7fd8:	910003fd 	mov	x29, sp
    7fdc:	2a0103f3 	mov	w19, w1
    7fe0:	2a0003f5 	mov	w21, w0
    7fe4:	12003c36 	and	w22, w1, #0xffff
    7fe8:	52801280 	mov	w0, #0x94                  	// #148
    7fec:	528000e1 	mov	w1, #0x7                   	// #7
    7ff0:	97ffff1f 	bl	7c6c <__libc_init@plt-0xf94>
    7ff4:	2a0003f4 	mov	w20, w0
    7ff8:	f0000008 	adrp	x8, a000 <vsnprintf@plt+0x1100>
    7ffc:	795e1908 	ldrh	w8, [x8, #3852]
    8000:	1ac80ac9 	udiv	w9, w22, w8
    8004:	1b08d929 	msub	w9, w9, w8, w22
    8008:	d000000a 	adrp	x10, a000 <vsnprintf@plt+0x1100>
    800c:	4b090108 	sub	w8, w8, w9
    8010:	0b13010b 	add	w11, w8, w19
    8014:	12003d6c 	and	w12, w11, #0xffff
    8018:	397c4148 	ldrb	w8, [x10, #3856]
    801c:	710ffd9f 	cmp	w12, #0x3ff
    8020:	4b09026a 	sub	w10, w19, w9
    8024:	1a8b814a 	csel	w10, w10, w11, hi	// hi = pmore
    8028:	7100013f 	cmp	w9, #0x0
    802c:	1a8a0273 	csel	w19, w19, w10, eq	// eq = none
    8030:	7100091f 	cmp	w8, #0x2
    8034:	540001e0 	b.eq	8070 <__libc_init@plt-0xb90>  // b.none
    8038:	7100051f 	cmp	w8, #0x1
    803c:	54000661 	b.ne	8108 <__libc_init@plt-0xaf8>  // b.any
    8040:	53083eb6 	ubfx	w22, w21, #8, #8
    8044:	52801360 	mov	w0, #0x9b                  	// #155
    8048:	2a1503e1 	mov	w1, w21
    804c:	97ffff08 	bl	7c6c <__libc_init@plt-0xf94>
    8050:	2a140014 	orr	w20, w0, w20
    8054:	52801380 	mov	w0, #0x9c                  	// #156
    8058:	2a1603e1 	mov	w1, w22
    805c:	97ffff04 	bl	7c6c <__libc_init@plt-0xf94>
    8060:	53047e68 	lsr	w8, w19, #4
    8064:	2a000295 	orr	w21, w20, w0
    8068:	121c1d14 	and	w20, w8, #0xff0
    806c:	1400001f 	b	80e8 <__libc_init@plt-0xb18>
    8070:	12003ea8 	and	w8, w21, #0xffff
    8074:	72003e7f 	tst	w19, #0xffff
    8078:	54000200 	b.eq	80b8 <__libc_init@plt-0xb48>  // b.none
    807c:	5283ffe9 	mov	w9, #0x1fff                	// #8191
    8080:	4b080121 	sub	w1, w9, w8
    8084:	53087c35 	lsr	w21, w1, #8
    8088:	52801360 	mov	w0, #0x9b                  	// #155
    808c:	97fffef8 	bl	7c6c <__libc_init@plt-0xf94>
    8090:	2a140014 	orr	w20, w0, w20
    8094:	52801380 	mov	w0, #0x9c                  	// #156
    8098:	2a1503e1 	mov	w1, w21
    809c:	97fffef4 	bl	7c6c <__libc_init@plt-0xf94>
    80a0:	52808008 	mov	w8, #0x400                 	// #1024
    80a4:	2a000295 	orr	w21, w20, w0
    80a8:	4b332113 	sub	w19, w8, w19, uxth
    80ac:	53047e68 	lsr	w8, w19, #4
    80b0:	121c5d14 	and	w20, w8, #0xffffff0
    80b4:	1400000d 	b	80e8 <__libc_init@plt-0xb18>
    80b8:	52840009 	mov	w9, #0x2000                	// #8192
    80bc:	4b080121 	sub	w1, w9, w8
    80c0:	53087c33 	lsr	w19, w1, #8
    80c4:	52801360 	mov	w0, #0x9b                  	// #155
    80c8:	97fffee9 	bl	7c6c <__libc_init@plt-0xf94>
    80cc:	2a140015 	orr	w21, w0, w20
    80d0:	52801380 	mov	w0, #0x9c                  	// #156
    80d4:	2a1303e1 	mov	w1, w19
    80d8:	97fffee5 	bl	7c6c <__libc_init@plt-0xf94>
    80dc:	2a1f03f3 	mov	w19, wzr
    80e0:	2a1f03f4 	mov	w20, wzr
    80e4:	2a0002b5 	orr	w21, w21, w0
    80e8:	52801340 	mov	w0, #0x9a                  	// #154
    80ec:	2a1303e1 	mov	w1, w19
    80f0:	97fffedf 	bl	7c6c <__libc_init@plt-0xf94>
    80f4:	2a0002b3 	orr	w19, w21, w0
    80f8:	52801240 	mov	w0, #0x92                  	// #146
    80fc:	2a1403e1 	mov	w1, w20
    8100:	97fffedb 	bl	7c6c <__libc_init@plt-0xf94>
    8104:	2a000274 	orr	w20, w19, w0
    8108:	2a1403e0 	mov	w0, w20
    810c:	a9424ff4 	ldp	x20, x19, [sp, #32]
    8110:	a94157f6 	ldp	x22, x21, [sp, #16]
    8114:	a8c37bfd 	ldp	x29, x30, [sp], #48
    8118:	d65f03c0 	ret
    811c:	5290c008 	mov	w8, #0x8600                	// #34304
    8120:	72b1d148 	movk	w8, #0x8e8a, lsl #16
    8124:	51000409 	sub	w9, w0, #0x1
    8128:	92401d2a 	and	x10, x9, #0xff
    812c:	12001d29 	and	w9, w9, #0xff
    8130:	d37df14a 	lsl	x10, x10, #3
    8134:	7100113f 	cmp	w9, #0x4
    8138:	1aca2508 	lsr	w8, w8, w10
    813c:	1a9f3101 	csel	w1, w8, wzr, cc	// cc = lo, ul, last
    8140:	52801220 	mov	w0, #0x91                  	// #145
    8144:	17fffeca 	b	7c6c <__libc_init@plt-0xf94>
    8148:	aa0003e8 	mov	x8, x0
    814c:	2a1f03e0 	mov	w0, wzr
    8150:	b0000009 	adrp	x9, 9000 <vsnprintf@plt+0x100>
    8154:	91214129 	add	x9, x9, #0x850
    8158:	ad400520 	ldp	q0, q1, [x9]
    815c:	ad410d22 	ldp	q2, q3, [x9, #32]
    8160:	f940292a 	ldr	x10, [x9, #80]
    8164:	3dc01124 	ldr	q4, [x9, #64]
    8168:	ad000500 	stp	q0, q1, [x8]
    816c:	f900290a 	str	x10, [x8, #80]
    8170:	ad019103 	stp	q3, q4, [x8, #48]
    8174:	3d800902 	str	q2, [x8, #32]
    8178:	d65f03c0 	ret
    817c:	d10443ff 	sub	sp, sp, #0x110
    8180:	a90b7bfd 	stp	x29, x30, [sp, #176]
    8184:	a90c6ffc 	stp	x28, x27, [sp, #192]
    8188:	a90d67fa 	stp	x26, x25, [sp, #208]
    818c:	a90e5ff8 	stp	x24, x23, [sp, #224]
    8190:	a90f57f6 	stp	x22, x21, [sp, #240]
    8194:	a9104ff4 	stp	x20, x19, [sp, #256]
    8198:	9102c3fd 	add	x29, sp, #0xb0
    819c:	d53bd05b 	mrs	x27, tpidr_el0
    81a0:	f9401768 	ldr	x8, [x27, #40]
    81a4:	6f00e400 	movi	v0.2d, #0x0
    81a8:	d0000009 	adrp	x9, a000 <vsnprintf@plt+0x1100>
    81ac:	5280008a 	mov	w10, #0x4                   	// #4
    81b0:	f81f83a8 	stur	x8, [x29, #-8]
    81b4:	910043f3 	add	x19, sp, #0x10
    81b8:	390033ff 	strb	wzr, [sp, #12]
    81bc:	3933012a 	strb	w10, [x9, #3264]
    81c0:	3c87c260 	stur	q0, [x19, #124]
    81c4:	ad0383e0 	stp	q0, q0, [sp, #112]
    81c8:	ad0283e0 	stp	q0, q0, [sp, #80]
    81cc:	ad0183e0 	stp	q0, q0, [sp, #48]
    81d0:	ad0083e0 	stp	q0, q0, [sp, #16]
    81d4:	f0ffffc1 	adrp	x1, 3000 <__libc_init@plt-0x5c00>
    81d8:	91210821 	add	x1, x1, #0x842
    81dc:	910043e0 	add	x0, sp, #0x10
    81e0:	52801002 	mov	w2, #0x80                  	// #128
    81e4:	52801003 	mov	w3, #0x80                  	// #128
    81e8:	528001e4 	mov	w4, #0xf                   	// #15
    81ec:	9400031d 	bl	8e60 <__strncpy_chk2@plt>
    81f0:	f0ffffc8 	adrp	x8, 3000 <__libc_init@plt-0x5c00>
    81f4:	52820009 	mov	w9, #0x1000                	// #4096
    81f8:	fd472100 	ldr	d0, [x8, #3648]
    81fc:	790133e9 	strh	w9, [sp, #152]
    8200:	fd004260 	str	d0, [x19, #128]
    8204:	910043e0 	add	x0, sp, #0x10
    8208:	97fffd9d 	bl	787c <__libc_init@plt-0x1384>
    820c:	5290d400 	mov	w0, #0x86a0                	// #34464
    8210:	72a00020 	movk	w0, #0x1, lsl #16
    8214:	940002bf 	bl	8d10 <usleep@plt>
    8218:	52801040 	mov	w0, #0x82                  	// #130
    821c:	52800061 	mov	w1, #0x3                   	// #3
    8220:	97fffe93 	bl	7c6c <__libc_init@plt-0xf94>
    8224:	2a0003f3 	mov	w19, w0
    8228:	52801040 	mov	w0, #0x82                  	// #130
    822c:	52801161 	mov	w1, #0x8b                  	// #139
    8230:	97fffe8f 	bl	7c6c <__libc_init@plt-0xf94>
    8234:	2a0003f4 	mov	w20, w0
    8238:	528013e0 	mov	w0, #0x9f                  	// #159
    823c:	52800041 	mov	w1, #0x2                   	// #2
    8240:	97fffe8b 	bl	7c6c <__libc_init@plt-0xf94>
    8244:	2a0003f5 	mov	w21, w0
    8248:	910033e1 	add	x1, sp, #0xc
    824c:	2a1f03e0 	mov	w0, wzr
    8250:	97fffec0 	bl	7d50 <__libc_init@plt-0xeb0>
    8254:	394033e5 	ldrb	w5, [sp, #12]
    8258:	2a0003f6 	mov	w22, w0
    825c:	f0ffffd9 	adrp	x25, 3000 <__libc_init@plt-0x5c00>
    8260:	91371b39 	add	x25, x25, #0xdc6
    8264:	f0ffffc2 	adrp	x2, 3000 <__libc_init@plt-0x5c00>
    8268:	911fac42 	add	x2, x2, #0x7eb
    826c:	f0ffffda 	adrp	x26, 3000 <__libc_init@plt-0x5c00>
    8270:	912ed75a 	add	x26, x26, #0xbb5
    8274:	52800080 	mov	w0, #0x4                   	// #4
    8278:	aa1903e1 	mov	x1, x25
    827c:	aa1a03e3 	mov	x3, x26
    8280:	528072a4 	mov	w4, #0x395                 	// #917
    8284:	9400027b 	bl	8c70 <__android_log_print@plt>
    8288:	910033e1 	add	x1, sp, #0xc
    828c:	52800020 	mov	w0, #0x1                   	// #1
    8290:	97fffeb0 	bl	7d50 <__libc_init@plt-0xeb0>
    8294:	394033e5 	ldrb	w5, [sp, #12]
    8298:	2a0003f7 	mov	w23, w0
    829c:	f0ffffc2 	adrp	x2, 3000 <__libc_init@plt-0x5c00>
    82a0:	912c9442 	add	x2, x2, #0xb25
    82a4:	52800080 	mov	w0, #0x4                   	// #4
    82a8:	aa1903e1 	mov	x1, x25
    82ac:	aa1a03e3 	mov	x3, x26
    82b0:	528072e4 	mov	w4, #0x397                 	// #919
    82b4:	9400026f 	bl	8c70 <__android_log_print@plt>
    82b8:	910033e1 	add	x1, sp, #0xc
    82bc:	528003e0 	mov	w0, #0x1f                  	// #31
    82c0:	97fffea4 	bl	7d50 <__libc_init@plt-0xeb0>
    82c4:	394033e5 	ldrb	w5, [sp, #12]
    82c8:	2a0003f8 	mov	w24, w0
    82cc:	f0ffffc2 	adrp	x2, 3000 <__libc_init@plt-0x5c00>
    82d0:	9126e842 	add	x2, x2, #0x9ba
    82d4:	528000c0 	mov	w0, #0x6                   	// #6
    82d8:	aa1903e1 	mov	x1, x25
    82dc:	aa1a03e3 	mov	x3, x26
    82e0:	52807344 	mov	w4, #0x39a                 	// #922
    82e4:	94000263 	bl	8c70 <__android_log_print@plt>
    82e8:	f9401768 	ldr	x8, [x27, #40]
    82ec:	f85f83a9 	ldur	x9, [x29, #-8]
    82f0:	eb09011f 	cmp	x8, x9
    82f4:	540001c1 	b.ne	832c <__libc_init@plt-0x8d4>  // b.any
    82f8:	2a130288 	orr	w8, w20, w19
    82fc:	2a150108 	orr	w8, w8, w21
    8300:	2a160108 	orr	w8, w8, w22
    8304:	2a170108 	orr	w8, w8, w23
    8308:	2a180100 	orr	w0, w8, w24
    830c:	a9504ff4 	ldp	x20, x19, [sp, #256]
    8310:	a94f57f6 	ldp	x22, x21, [sp, #240]
    8314:	a94e5ff8 	ldp	x24, x23, [sp, #224]
    8318:	a94d67fa 	ldp	x26, x25, [sp, #208]
    831c:	a94c6ffc 	ldp	x28, x27, [sp, #192]
    8320:	a94b7bfd 	ldp	x29, x30, [sp, #176]
    8324:	910443ff 	add	sp, sp, #0x110
    8328:	d65f03c0 	ret
    832c:	94000271 	bl	8cf0 <__stack_chk_fail@plt>
    8330:	17fffe38 	b	7c10 <__libc_init@plt-0xff0>
    8334:	d0000008 	adrp	x8, a000 <vsnprintf@plt+0x1100>
    8338:	12001c09 	and	w9, w0, #0xff
    833c:	71000d3f 	cmp	w9, #0x3
    8340:	39330100 	strb	w0, [x8, #3264]
    8344:	54000188 	b.hi	8374 <__libc_init@plt-0x88c>  // b.pmore
    8348:	92401c08 	and	x8, x0, #0xff
    834c:	f0ffffc9 	adrp	x9, 3000 <__libc_init@plt-0x5c00>
    8350:	913cb129 	add	x9, x9, #0xf2c
    8354:	1000008a 	adr	x10, 8364 <__libc_init@plt-0x89c>
    8358:	3868692b 	ldrb	w11, [x9, x8]
    835c:	8b0b094a 	add	x10, x10, x11, lsl #2
    8360:	d61f0140 	br	x10
    8364:	d0000008 	adrp	x8, a000 <vsnprintf@plt+0x1100>
    8368:	52800049 	mov	w9, #0x2                   	// #2
    836c:	52800f41 	mov	w1, #0x7a                  	// #122
    8370:	14000007 	b	838c <__libc_init@plt-0x874>
    8374:	2a1f03e0 	mov	w0, wzr
    8378:	2a1f03e1 	mov	w1, wzr
    837c:	17fffe3c 	b	7c6c <__libc_init@plt-0xf94>
    8380:	d0000008 	adrp	x8, a000 <vsnprintf@plt+0x1100>
    8384:	52800029 	mov	w9, #0x1                   	// #1
    8388:	52800ea1 	mov	w1, #0x75                  	// #117
    838c:	528010a0 	mov	w0, #0x85                  	// #133
    8390:	393c2109 	strb	w9, [x8, #3848]
    8394:	d0000008 	adrp	x8, a000 <vsnprintf@plt+0x1100>
    8398:	913c1108 	add	x8, x8, #0xf04
    839c:	1400000c 	b	83cc <__libc_init@plt-0x834>
    83a0:	d0000008 	adrp	x8, a000 <vsnprintf@plt+0x1100>
    83a4:	52800029 	mov	w9, #0x1                   	// #1
    83a8:	52800ea1 	mov	w1, #0x75                  	// #117
    83ac:	14000004 	b	83bc <__libc_init@plt-0x844>
    83b0:	d0000008 	adrp	x8, a000 <vsnprintf@plt+0x1100>
    83b4:	52800049 	mov	w9, #0x2                   	// #2
    83b8:	52800f41 	mov	w1, #0x7a                  	// #122
    83bc:	528012a0 	mov	w0, #0x95                  	// #149
    83c0:	393c4109 	strb	w9, [x8, #3856]
    83c4:	d0000008 	adrp	x8, a000 <vsnprintf@plt+0x1100>
    83c8:	913c3108 	add	x8, x8, #0xf0c
    83cc:	52800049 	mov	w9, #0x2                   	// #2
    83d0:	79000109 	strh	w9, [x8]
    83d4:	17fffe26 	b	7c6c <__libc_init@plt-0xf94>
    83d8:	d10103ff 	sub	sp, sp, #0x40
    83dc:	a9017bfd 	stp	x29, x30, [sp, #16]
    83e0:	f90013f5 	str	x21, [sp, #32]
    83e4:	a9034ff4 	stp	x20, x19, [sp, #48]
    83e8:	910043fd 	add	x29, sp, #0x10
    83ec:	2a0003e5 	mov	w5, w0
    83f0:	1e281000 	fmov	s0, #1.250000000000000000e-01
    83f4:	1e220001 	scvtf	s1, w0
    83f8:	1e200820 	fmul	s0, s1, s0
    83fc:	1e380013 	fcvtzs	w19, s0
    8400:	1e230261 	ucvtf	s1, w19
    8404:	1e213801 	fsub	s1, s0, s1
    8408:	1e18d834 	fcvtzs	w20, s1, #10
    840c:	1e22c000 	fcvt	d0, s0
    8410:	f0ffffc1 	adrp	x1, 3000 <__libc_init@plt-0x5c00>
    8414:	91371821 	add	x1, x1, #0xdc6
    8418:	f0ffffc2 	adrp	x2, 3000 <__libc_init@plt-0x5c00>
    841c:	91348842 	add	x2, x2, #0xd22
    8420:	f0ffffc3 	adrp	x3, 3000 <__libc_init@plt-0x5c00>
    8424:	91375463 	add	x3, x3, #0xdd5
    8428:	52800080 	mov	w0, #0x4                   	// #4
    842c:	52807d64 	mov	w4, #0x3eb                 	// #1003
    8430:	2a1303e6 	mov	w6, w19
    8434:	2a1403e7 	mov	w7, w20
    8438:	b90003ff 	str	wzr, [sp]
    843c:	9400020d 	bl	8c70 <__android_log_print@plt>
    8440:	52801040 	mov	w0, #0x82                  	// #130
    8444:	52801161 	mov	w1, #0x8b                  	// #139
    8448:	97fffe09 	bl	7c6c <__libc_init@plt-0xf94>
    844c:	2a0003f5 	mov	w21, w0
    8450:	d0000008 	adrp	x8, a000 <vsnprintf@plt+0x1100>
    8454:	39730108 	ldrb	w8, [x8, #3264]
    8458:	51000909 	sub	w9, w8, #0x2
    845c:	7100093f 	cmp	w9, #0x2
    8460:	540000e3 	b.cc	847c <__libc_init@plt-0x784>  // b.lo, b.ul, b.last
    8464:	7100051f 	cmp	w8, #0x1
    8468:	54000108 	b.hi	8488 <__libc_init@plt-0x778>  // b.pmore
    846c:	2a1303e0 	mov	w0, w19
    8470:	2a1403e1 	mov	w1, w20
    8474:	97fffe82 	bl	7e7c <__libc_init@plt-0xd84>
    8478:	14000004 	b	8488 <__libc_init@plt-0x778>
    847c:	2a1303e0 	mov	w0, w19
    8480:	2a1403e1 	mov	w1, w20
    8484:	97fffed2 	bl	7fcc <__libc_init@plt-0xc34>
    8488:	2a1503e0 	mov	w0, w21
    848c:	a9434ff4 	ldp	x20, x19, [sp, #48]
    8490:	f94013f5 	ldr	x21, [sp, #32]
    8494:	a9417bfd 	ldp	x29, x30, [sp, #16]
    8498:	910103ff 	add	sp, sp, #0x40
    849c:	d65f03c0 	ret
    84a0:	a9be7bfd 	stp	x29, x30, [sp, #-32]!
    84a4:	a9014ff4 	stp	x20, x19, [sp, #16]
    84a8:	910003fd 	mov	x29, sp
    84ac:	937e7c13 	sbfiz	x19, x0, #2, #32
    84b0:	f0ffffc8 	adrp	x8, 3000 <__libc_init@plt-0x5c00>
    84b4:	913ba108 	add	x8, x8, #0xee8
    84b8:	b8736901 	ldr	w1, [x8, x19]
    84bc:	528013e0 	mov	w0, #0x9f                  	// #159
    84c0:	97fffdeb 	bl	7c6c <__libc_init@plt-0xf94>
    84c4:	f0ffffc8 	adrp	x8, 3000 <__libc_init@plt-0x5c00>
    84c8:	913a9108 	add	x8, x8, #0xea4
    84cc:	b8736913 	ldr	w19, [x8, x19]
    84d0:	2a0003f4 	mov	w20, w0
    84d4:	528010c0 	mov	w0, #0x86                  	// #134
    84d8:	2a1303e1 	mov	w1, w19
    84dc:	97fffde4 	bl	7c6c <__libc_init@plt-0xf94>
    84e0:	2a140014 	orr	w20, w0, w20
    84e4:	528012c0 	mov	w0, #0x96                  	// #150
    84e8:	2a1303e1 	mov	w1, w19
    84ec:	97fffde0 	bl	7c6c <__libc_init@plt-0xf94>
    84f0:	2a000280 	orr	w0, w20, w0
    84f4:	a9414ff4 	ldp	x20, x19, [sp, #16]
    84f8:	a8c27bfd 	ldp	x29, x30, [sp], #32
    84fc:	d65f03c0 	ret
    8500:	d0000008 	adrp	x8, a000 <vsnprintf@plt+0x1100>
    8504:	39730108 	ldrb	w8, [x8, #3264]
    8508:	71000d1f 	cmp	w8, #0x3
    850c:	540000e8 	b.hi	8528 <__libc_init@plt-0x6d8>  // b.pmore
    8510:	531d7108 	lsl	w8, w8, #3
    8514:	52909089 	mov	w9, #0x8484                	// #33924
    8518:	72b29289 	movk	w9, #0x9494, lsl #16
    851c:	1ac82520 	lsr	w0, w9, w8
    8520:	528010e1 	mov	w1, #0x87                  	// #135
    8524:	17fffdd2 	b	7c6c <__libc_init@plt-0xf94>
    8528:	2a1f03e0 	mov	w0, wzr
    852c:	d65f03c0 	ret
    8530:	a9be7bfd 	stp	x29, x30, [sp, #-32]!
    8534:	f9000bf3 	str	x19, [sp, #16]
    8538:	910003fd 	mov	x29, sp
    853c:	d0000008 	adrp	x8, a000 <vsnprintf@plt+0x1100>
    8540:	39730108 	ldrb	w8, [x8, #3264]
    8544:	71000d1f 	cmp	w8, #0x3
    8548:	54000128 	b.hi	856c <__libc_init@plt-0x694>  // b.pmore
    854c:	531d7108 	lsl	w8, w8, #3
    8550:	52909089 	mov	w9, #0x8484                	// #33924
    8554:	72b29289 	movk	w9, #0x9494, lsl #16
    8558:	1ac82520 	lsr	w0, w9, w8
    855c:	528000e1 	mov	w1, #0x7                   	// #7
    8560:	97fffdc3 	bl	7c6c <__libc_init@plt-0xf94>
    8564:	2a0003f3 	mov	w19, w0
    8568:	14000002 	b	8570 <__libc_init@plt-0x690>
    856c:	2a1f03f3 	mov	w19, wzr
    8570:	52801100 	mov	w0, #0x88                  	// #136
    8574:	2a1f03e1 	mov	w1, wzr
    8578:	97fffdbd 	bl	7c6c <__libc_init@plt-0xf94>
    857c:	52801120 	mov	w0, #0x89                  	// #137
    8580:	2a1f03e1 	mov	w1, wzr
    8584:	97fffdba 	bl	7c6c <__libc_init@plt-0xf94>
    8588:	528010e0 	mov	w0, #0x87                  	// #135
    858c:	2a1f03e1 	mov	w1, wzr
    8590:	97fffdb7 	bl	7c6c <__libc_init@plt-0xf94>
    8594:	528011e0 	mov	w0, #0x8f                  	// #143
    8598:	2a1f03e1 	mov	w1, wzr
    859c:	97fffdb4 	bl	7c6c <__libc_init@plt-0xf94>
    85a0:	52801300 	mov	w0, #0x98                  	// #152
    85a4:	2a1f03e1 	mov	w1, wzr
    85a8:	97fffdb1 	bl	7c6c <__libc_init@plt-0xf94>
    85ac:	52801320 	mov	w0, #0x99                  	// #153
    85b0:	2a1f03e1 	mov	w1, wzr
    85b4:	97fffdae 	bl	7c6c <__libc_init@plt-0xf94>
    85b8:	528012e0 	mov	w0, #0x97                  	// #151
    85bc:	2a1f03e1 	mov	w1, wzr
    85c0:	97fffdab 	bl	7c6c <__libc_init@plt-0xf94>
    85c4:	52801240 	mov	w0, #0x92                  	// #146
    85c8:	2a1f03e1 	mov	w1, wzr
    85cc:	97fffda8 	bl	7c6c <__libc_init@plt-0xf94>
    85d0:	2a1303e0 	mov	w0, w19
    85d4:	f9400bf3 	ldr	x19, [sp, #16]
    85d8:	a8c27bfd 	ldp	x29, x30, [sp], #32
    85dc:	d65f03c0 	ret
    85e0:	2a1f03e0 	mov	w0, wzr
    85e4:	d65f03c0 	ret
    85e8:	d10103ff 	sub	sp, sp, #0x40
    85ec:	a9027bfd 	stp	x29, x30, [sp, #32]
    85f0:	f9001bf3 	str	x19, [sp, #48]
    85f4:	910083fd 	add	x29, sp, #0x20
    85f8:	d53bd053 	mrs	x19, tpidr_el0
    85fc:	f9401668 	ldr	x8, [x19, #40]
    8600:	d0000009 	adrp	x9, a000 <vsnprintf@plt+0x1100>
    8604:	f81f83a8 	stur	x8, [x29, #-8]
    8608:	39730128 	ldrb	w8, [x9, #3264]
    860c:	71000d1f 	cmp	w8, #0x3
    8610:	54000b88 	b.hi	8780 <__libc_init@plt-0x480>  // b.pmore
    8614:	f0ffffc9 	adrp	x9, 3000 <__libc_init@plt-0x5c00>
    8618:	913cc129 	add	x9, x9, #0xf30
    861c:	1000008a 	adr	x10, 862c <__libc_init@plt-0x5d4>
    8620:	3868692b 	ldrb	w11, [x9, x8]
    8624:	8b0b094a 	add	x10, x10, x11, lsl #2
    8628:	d61f0140 	br	x10
    862c:	381f43bf 	sturb	wzr, [x29, #-12]
    8630:	390043ff 	strb	wzr, [sp, #16]
    8634:	390033ff 	strb	wzr, [sp, #12]
    8638:	390023ff 	strb	wzr, [sp, #8]
    863c:	d10033a1 	sub	x1, x29, #0xc
    8640:	52800100 	mov	w0, #0x8                   	// #8
    8644:	97fffdc3 	bl	7d50 <__libc_init@plt-0xeb0>
    8648:	910043e1 	add	x1, sp, #0x10
    864c:	52800120 	mov	w0, #0x9                   	// #9
    8650:	97fffdc0 	bl	7d50 <__libc_init@plt-0xeb0>
    8654:	910033e1 	add	x1, sp, #0xc
    8658:	528000e0 	mov	w0, #0x7                   	// #7
    865c:	97fffdbd 	bl	7d50 <__libc_init@plt-0xeb0>
    8660:	910023e1 	add	x1, sp, #0x8
    8664:	528001e0 	mov	w0, #0xf                   	// #15
    8668:	14000020 	b	86e8 <__libc_init@plt-0x518>
    866c:	381f43bf 	sturb	wzr, [x29, #-12]
    8670:	390043ff 	strb	wzr, [sp, #16]
    8674:	390033ff 	strb	wzr, [sp, #12]
    8678:	390023ff 	strb	wzr, [sp, #8]
    867c:	d10033a1 	sub	x1, x29, #0xc
    8680:	52800300 	mov	w0, #0x18                  	// #24
    8684:	97fffdb3 	bl	7d50 <__libc_init@plt-0xeb0>
    8688:	910043e1 	add	x1, sp, #0x10
    868c:	52800320 	mov	w0, #0x19                  	// #25
    8690:	97fffdb0 	bl	7d50 <__libc_init@plt-0xeb0>
    8694:	910033e1 	add	x1, sp, #0xc
    8698:	528002e0 	mov	w0, #0x17                  	// #23
    869c:	97fffdad 	bl	7d50 <__libc_init@plt-0xeb0>
    86a0:	910023e1 	add	x1, sp, #0x8
    86a4:	52800240 	mov	w0, #0x12                  	// #18
    86a8:	1400002c 	b	8758 <__libc_init@plt-0x4a8>
    86ac:	381f43bf 	sturb	wzr, [x29, #-12]
    86b0:	390043ff 	strb	wzr, [sp, #16]
    86b4:	390033ff 	strb	wzr, [sp, #12]
    86b8:	390023ff 	strb	wzr, [sp, #8]
    86bc:	d10033a1 	sub	x1, x29, #0xc
    86c0:	52800300 	mov	w0, #0x18                  	// #24
    86c4:	97fffda3 	bl	7d50 <__libc_init@plt-0xeb0>
    86c8:	910043e1 	add	x1, sp, #0x10
    86cc:	52800320 	mov	w0, #0x19                  	// #25
    86d0:	97fffda0 	bl	7d50 <__libc_init@plt-0xeb0>
    86d4:	910033e1 	add	x1, sp, #0xc
    86d8:	528002e0 	mov	w0, #0x17                  	// #23
    86dc:	97fffd9d 	bl	7d50 <__libc_init@plt-0xeb0>
    86e0:	910023e1 	add	x1, sp, #0x8
    86e4:	52800240 	mov	w0, #0x12                  	// #18
    86e8:	97fffd9a 	bl	7d50 <__libc_init@plt-0xeb0>
    86ec:	394043e8 	ldrb	w8, [sp, #16]
    86f0:	394023e9 	ldrb	w9, [sp, #8]
    86f4:	385f43aa 	ldurb	w10, [x29, #-12]
    86f8:	394033eb 	ldrb	w11, [sp, #12]
    86fc:	12001108 	and	w8, w8, #0x1f
    8700:	12000529 	and	w9, w9, #0x3
    8704:	5280800c 	mov	w12, #0x400                 	// #1024
    8708:	3318110a 	bfi	w10, w8, #8, #5
    870c:	3318052b 	bfi	w11, w9, #8, #2
    8710:	52003148 	eor	w8, w10, #0x1fff
    8714:	4b0b0189 	sub	w9, w12, w11
    8718:	1400001c 	b	8788 <__libc_init@plt-0x478>
    871c:	381f43bf 	sturb	wzr, [x29, #-12]
    8720:	390043ff 	strb	wzr, [sp, #16]
    8724:	390033ff 	strb	wzr, [sp, #12]
    8728:	390023ff 	strb	wzr, [sp, #8]
    872c:	d10033a1 	sub	x1, x29, #0xc
    8730:	52800100 	mov	w0, #0x8                   	// #8
    8734:	97fffd87 	bl	7d50 <__libc_init@plt-0xeb0>
    8738:	910043e1 	add	x1, sp, #0x10
    873c:	52800120 	mov	w0, #0x9                   	// #9
    8740:	97fffd84 	bl	7d50 <__libc_init@plt-0xeb0>
    8744:	910033e1 	add	x1, sp, #0xc
    8748:	528000e0 	mov	w0, #0x7                   	// #7
    874c:	97fffd81 	bl	7d50 <__libc_init@plt-0xeb0>
    8750:	910023e1 	add	x1, sp, #0x8
    8754:	528001e0 	mov	w0, #0xf                   	// #15
    8758:	97fffd7e 	bl	7d50 <__libc_init@plt-0xeb0>
    875c:	394043ea 	ldrb	w10, [sp, #16]
    8760:	394023eb 	ldrb	w11, [sp, #8]
    8764:	385f43a8 	ldurb	w8, [x29, #-12]
    8768:	394033e9 	ldrb	w9, [sp, #12]
    876c:	1200114a 	and	w10, w10, #0x1f
    8770:	1200056b 	and	w11, w11, #0x3
    8774:	33181148 	bfi	w8, w10, #8, #5
    8778:	33180569 	bfi	w9, w11, #8, #2
    877c:	14000003 	b	8788 <__libc_init@plt-0x478>
    8780:	2a1f03e8 	mov	w8, wzr
    8784:	2a1f03e9 	mov	w9, wzr
    8788:	f940166a 	ldr	x10, [x19, #40]
    878c:	f85f83ab 	ldur	x11, [x29, #-8]
    8790:	eb0b015f 	cmp	x10, x11
    8794:	54000201 	b.ne	87d4 <__libc_init@plt-0x42c>  // b.any
    8798:	1e230100 	ucvtf	s0, w8
    879c:	1e241001 	fmov	s1, #8.000000000000000000e+00
    87a0:	1e230122 	ucvtf	s2, w9
    87a4:	52a78008 	mov	w8, #0x3c000000            	// #1006632960
    87a8:	1e270103 	fmov	s3, w8
    87ac:	1e210800 	fmul	s0, s0, s1
    87b0:	1e230841 	fmul	s1, s2, s3
    87b4:	1e212800 	fadd	s0, s0, s1
    87b8:	1e2703e1 	fmov	s1, wzr
    87bc:	1e212800 	fadd	s0, s0, s1
    87c0:	1e380000 	fcvtzs	w0, s0
    87c4:	f9401bf3 	ldr	x19, [sp, #48]
    87c8:	a9427bfd 	ldp	x29, x30, [sp, #32]
    87cc:	910103ff 	add	sp, sp, #0x40
    87d0:	d65f03c0 	ret
    87d4:	94000147 	bl	8cf0 <__stack_chk_fail@plt>
    87d8:	2a1f03e0 	mov	w0, wzr
    87dc:	d65f03c0 	ret
    87e0:	d10143ff 	sub	sp, sp, #0x50
    87e4:	a9027bfd 	stp	x29, x30, [sp, #32]
    87e8:	a90357f6 	stp	x22, x21, [sp, #48]
    87ec:	a9044ff4 	stp	x20, x19, [sp, #64]
    87f0:	910083fd 	add	x29, sp, #0x20
    87f4:	d53bd056 	mrs	x22, tpidr_el0
    87f8:	f94016c8 	ldr	x8, [x22, #40]
    87fc:	2a0003f3 	mov	w19, w0
    8800:	f81f83a8 	stur	x8, [x29, #-8]
    8804:	f0ffffc0 	adrp	x0, 3000 <__libc_init@plt-0x5c00>
    8808:	91204800 	add	x0, x0, #0x812
    880c:	2a1f03e1 	mov	w1, wzr
    8810:	940001a8 	bl	8eb0 <access@plt>
    8814:	37f80560 	tbnz	w0, #31, 88c0 <__libc_init@plt-0x340>
    8818:	d0000000 	adrp	x0, a000 <vsnprintf@plt+0x1100>
    881c:	913c5000 	add	x0, x0, #0xf14
    8820:	94000148 	bl	8d40 <pthread_mutex_lock@plt>
    8824:	f0ffffc0 	adrp	x0, 3000 <__libc_init@plt-0x5c00>
    8828:	91204800 	add	x0, x0, #0x812
    882c:	52800041 	mov	w1, #0x2                   	// #2
    8830:	94000190 	bl	8e70 <__open_2@plt>
    8834:	37f80240 	tbnz	w0, #31, 887c <__libc_init@plt-0x384>
    8838:	2a0003f4 	mov	w20, w0
    883c:	a9007fff 	stp	xzr, xzr, [sp]
    8840:	b90013ff 	str	wzr, [sp, #16]
    8844:	910003e0 	mov	x0, sp
    8848:	2a1303e4 	mov	w4, w19
    884c:	94000078 	bl	8a2c <__libc_init@plt-0x1d4>
    8850:	93407c02 	sxtw	x2, w0
    8854:	910003e1 	mov	x1, sp
    8858:	2a1403e0 	mov	w0, w20
    885c:	52800283 	mov	w3, #0x14                  	// #20
    8860:	94000198 	bl	8ec0 <__write_chk@plt>
    8864:	aa0003f5 	mov	x21, x0
    8868:	2a1403e0 	mov	w0, w20
    886c:	94000189 	bl	8e90 <close@plt>
    8870:	2a1f03f3 	mov	w19, wzr
    8874:	310006bf 	cmn	w21, #0x1
    8878:	54000081 	b.ne	8888 <__libc_init@plt-0x378>  // b.any
    887c:	94000195 	bl	8ed0 <__errno@plt>
    8880:	b9400008 	ldr	w8, [x0]
    8884:	4b0803f3 	neg	w19, w8
    8888:	d0000000 	adrp	x0, a000 <vsnprintf@plt+0x1100>
    888c:	913c5000 	add	x0, x0, #0xf14
    8890:	94000130 	bl	8d50 <pthread_mutex_unlock@plt>
    8894:	36f80313 	tbz	w19, #31, 88f4 <__libc_init@plt-0x30c>
    8898:	f0ffffc1 	adrp	x1, 3000 <__libc_init@plt-0x5c00>
    889c:	911c1421 	add	x1, x1, #0x705
    88a0:	f0ffffc2 	adrp	x2, 3000 <__libc_init@plt-0x5c00>
    88a4:	91286842 	add	x2, x2, #0xa1a
    88a8:	f0ffffc3 	adrp	x3, 3000 <__libc_init@plt-0x5c00>
    88ac:	912a0463 	add	x3, x3, #0xa81
    88b0:	528000c0 	mov	w0, #0x6                   	// #6
    88b4:	2a1303e4 	mov	w4, w19
    88b8:	940000ee 	bl	8c70 <__android_log_print@plt>
    88bc:	1400000e 	b	88f4 <__libc_init@plt-0x30c>
    88c0:	f0ffffc1 	adrp	x1, 3000 <__libc_init@plt-0x5c00>
    88c4:	911c1421 	add	x1, x1, #0x705
    88c8:	f0ffffc2 	adrp	x2, 3000 <__libc_init@plt-0x5c00>
    88cc:	91259442 	add	x2, x2, #0x965
    88d0:	f0ffffc3 	adrp	x3, 3000 <__libc_init@plt-0x5c00>
    88d4:	912a0463 	add	x3, x3, #0xa81
    88d8:	f0ffffc4 	adrp	x4, 3000 <__libc_init@plt-0x5c00>
    88dc:	91204884 	add	x4, x4, #0x812
    88e0:	528000c0 	mov	w0, #0x6                   	// #6
    88e4:	940000e3 	bl	8c70 <__android_log_print@plt>
    88e8:	9400017a 	bl	8ed0 <__errno@plt>
    88ec:	b9400008 	ldr	w8, [x0]
    88f0:	4b0803f3 	neg	w19, w8
    88f4:	f94016c8 	ldr	x8, [x22, #40]
    88f8:	f85f83a9 	ldur	x9, [x29, #-8]
    88fc:	eb09011f 	cmp	x8, x9
    8900:	540000e1 	b.ne	891c <__libc_init@plt-0x2e4>  // b.any
    8904:	2a1303e0 	mov	w0, w19
    8908:	a9444ff4 	ldp	x20, x19, [sp, #64]
    890c:	a94357f6 	ldp	x22, x21, [sp, #48]
    8910:	a9427bfd 	ldp	x29, x30, [sp, #32]
    8914:	910143ff 	add	sp, sp, #0x50
    8918:	d65f03c0 	ret
    891c:	940000f5 	bl	8cf0 <__stack_chk_fail@plt>
    8920:	d10143ff 	sub	sp, sp, #0x50
    8924:	a9027bfd 	stp	x29, x30, [sp, #32]
    8928:	f9001bf5 	str	x21, [sp, #48]
    892c:	a9044ff4 	stp	x20, x19, [sp, #64]
    8930:	910083fd 	add	x29, sp, #0x20
    8934:	d53bd055 	mrs	x21, tpidr_el0
    8938:	f94016a8 	ldr	x8, [x21, #40]
    893c:	f81f83a8 	stur	x8, [x29, #-8]
    8940:	f0ffffc0 	adrp	x0, 3000 <__libc_init@plt-0x5c00>
    8944:	91204800 	add	x0, x0, #0x812
    8948:	2a1f03e1 	mov	w1, wzr
    894c:	94000159 	bl	8eb0 <access@plt>
    8950:	37f80520 	tbnz	w0, #31, 89f4 <__libc_init@plt-0x20c>
    8954:	d0000000 	adrp	x0, a000 <vsnprintf@plt+0x1100>
    8958:	913c5000 	add	x0, x0, #0xf14
    895c:	940000f9 	bl	8d40 <pthread_mutex_lock@plt>
    8960:	a9007fff 	stp	xzr, xzr, [sp]
    8964:	b90013ff 	str	wzr, [sp, #16]
    8968:	f0ffffc0 	adrp	x0, 3000 <__libc_init@plt-0x5c00>
    896c:	91204800 	add	x0, x0, #0x812
    8970:	2a1f03e1 	mov	w1, wzr
    8974:	9400013f 	bl	8e70 <__open_2@plt>
    8978:	2a0003f3 	mov	w19, w0
    897c:	37f801c0 	tbnz	w0, #31, 89b4 <__libc_init@plt-0x24c>
    8980:	910003e1 	mov	x1, sp
    8984:	2a1303e0 	mov	w0, w19
    8988:	52800282 	mov	w2, #0x14                  	// #20
    898c:	94000155 	bl	8ee0 <read@plt>
    8990:	aa0003f4 	mov	x20, x0
    8994:	2a1303e0 	mov	w0, w19
    8998:	9400013e 	bl	8e90 <close@plt>
    899c:	3100069f 	cmn	w20, #0x1
    89a0:	540000a0 	b.eq	89b4 <__libc_init@plt-0x24c>  // b.none
    89a4:	910003e0 	mov	x0, sp
    89a8:	94000152 	bl	8ef0 <atoi@plt>
    89ac:	2a0003f3 	mov	w19, w0
    89b0:	1400000d 	b	89e4 <__libc_init@plt-0x21c>
    89b4:	f0ffffc1 	adrp	x1, 3000 <__libc_init@plt-0x5c00>
    89b8:	911c1421 	add	x1, x1, #0x705
    89bc:	f0ffffc2 	adrp	x2, 3000 <__libc_init@plt-0x5c00>
    89c0:	9128d042 	add	x2, x2, #0xa34
    89c4:	f0ffffc3 	adrp	x3, 3000 <__libc_init@plt-0x5c00>
    89c8:	912d3063 	add	x3, x3, #0xb4c
    89cc:	528000c0 	mov	w0, #0x6                   	// #6
    89d0:	2a1303e4 	mov	w4, w19
    89d4:	940000a7 	bl	8c70 <__android_log_print@plt>
    89d8:	9400013e 	bl	8ed0 <__errno@plt>
    89dc:	b9400008 	ldr	w8, [x0]
    89e0:	4b0803f3 	neg	w19, w8
    89e4:	d0000000 	adrp	x0, a000 <vsnprintf@plt+0x1100>
    89e8:	913c5000 	add	x0, x0, #0xf14
    89ec:	940000d9 	bl	8d50 <pthread_mutex_unlock@plt>
    89f0:	14000004 	b	8a00 <__libc_init@plt-0x200>
    89f4:	94000137 	bl	8ed0 <__errno@plt>
    89f8:	b9400008 	ldr	w8, [x0]
    89fc:	4b0803f3 	neg	w19, w8
    8a00:	f94016a8 	ldr	x8, [x21, #40]
    8a04:	f85f83a9 	ldur	x9, [x29, #-8]
    8a08:	eb09011f 	cmp	x8, x9
    8a0c:	540000e1 	b.ne	8a28 <__libc_init@plt-0x1d8>  // b.any
    8a10:	2a1303e0 	mov	w0, w19
    8a14:	a9444ff4 	ldp	x20, x19, [sp, #64]
    8a18:	f9401bf5 	ldr	x21, [sp, #48]
    8a1c:	a9427bfd 	ldp	x29, x30, [sp, #32]
    8a20:	910143ff 	add	sp, sp, #0x50
    8a24:	d65f03c0 	ret
    8a28:	940000b2 	bl	8cf0 <__stack_chk_fail@plt>
    8a2c:	d10443ff 	sub	sp, sp, #0x110
    8a30:	a90f7bfd 	stp	x29, x30, [sp, #240]
    8a34:	a9104ffc 	stp	x28, x19, [sp, #256]
    8a38:	9103c3fd 	add	x29, sp, #0xf0
    8a3c:	ad0007e0 	stp	q0, q1, [sp]
    8a40:	a9399ba5 	stp	x5, x6, [x29, #-104]
    8a44:	f81903a4 	stur	x4, [x29, #-112]
    8a48:	f81a83a7 	stur	x7, [x29, #-88]
    8a4c:	ad010fe2 	stp	q2, q3, [sp, #32]
    8a50:	ad0217e4 	stp	q4, q5, [sp, #64]
    8a54:	ad031fe6 	stp	q6, q7, [sp, #96]
    8a58:	d53bd053 	mrs	x19, tpidr_el0
    8a5c:	f9401668 	ldr	x8, [x19, #40]
    8a60:	6f00e400 	movi	v0.2d, #0x0
    8a64:	f81f83a8 	stur	x8, [x29, #-8]
    8a68:	d101c3a8 	sub	x8, x29, #0x70
    8a6c:	910083a9 	add	x9, x29, #0x20
    8a70:	91008108 	add	x8, x8, #0x20
    8a74:	910003ea 	mov	x10, sp
    8a78:	ad3e83a0 	stp	q0, q0, [x29, #-48]
    8a7c:	9102014a 	add	x10, x10, #0x80
    8a80:	928003eb 	mov	x11, #0xffffffffffffffe0    	// #-32
    8a84:	f2dff00b 	movk	x11, #0xff80, lsl #32
    8a88:	a93d23a9 	stp	x9, x8, [x29, #-48]
    8a8c:	a93e2faa 	stp	x10, x11, [x29, #-32]
    8a90:	ad7e87a0 	ldp	q0, q1, [x29, #-48]
    8a94:	ad3d87a0 	stp	q0, q1, [x29, #-80]
    8a98:	f0ffffc2 	adrp	x2, 3000 <__libc_init@plt-0x5c00>
    8a9c:	912a5442 	add	x2, x2, #0xa95
    8aa0:	d10143a3 	sub	x3, x29, #0x50
    8aa4:	52800281 	mov	w1, #0x14                  	// #20
    8aa8:	94000116 	bl	8f00 <vsnprintf@plt>
    8aac:	f9401668 	ldr	x8, [x19, #40]
    8ab0:	f85f83a9 	ldur	x9, [x29, #-8]
    8ab4:	eb09011f 	cmp	x8, x9
    8ab8:	540000a1 	b.ne	8acc <__libc_init@plt-0x134>  // b.any
    8abc:	a9504ffc 	ldp	x28, x19, [sp, #256]
    8ac0:	a94f7bfd 	ldp	x29, x30, [sp, #240]
    8ac4:	910443ff 	add	sp, sp, #0x110
    8ac8:	d65f03c0 	ret
    8acc:	94000089 	bl	8cf0 <__stack_chk_fail@plt>
    8ad0:	d10143ff 	sub	sp, sp, #0x50
    8ad4:	a9027bfd 	stp	x29, x30, [sp, #32]
    8ad8:	f9001bf5 	str	x21, [sp, #48]
    8adc:	a9044ff4 	stp	x20, x19, [sp, #64]
    8ae0:	910083fd 	add	x29, sp, #0x20
    8ae4:	d53bd055 	mrs	x21, tpidr_el0
    8ae8:	f94016a8 	ldr	x8, [x21, #40]
    8aec:	f81f83a8 	stur	x8, [x29, #-8]
    8af0:	f0ffffc0 	adrp	x0, 3000 <__libc_init@plt-0x5c00>
    8af4:	91253800 	add	x0, x0, #0x94e
    8af8:	2a1f03e1 	mov	w1, wzr
    8afc:	940000ed 	bl	8eb0 <access@plt>
    8b00:	37f80520 	tbnz	w0, #31, 8ba4 <__libc_init@plt-0x5c>
    8b04:	d0000000 	adrp	x0, a000 <vsnprintf@plt+0x1100>
    8b08:	913cf000 	add	x0, x0, #0xf3c
    8b0c:	9400008d 	bl	8d40 <pthread_mutex_lock@plt>
    8b10:	a9007fff 	stp	xzr, xzr, [sp]
    8b14:	b90013ff 	str	wzr, [sp, #16]
    8b18:	f0ffffc0 	adrp	x0, 3000 <__libc_init@plt-0x5c00>
    8b1c:	91253800 	add	x0, x0, #0x94e
    8b20:	2a1f03e1 	mov	w1, wzr
    8b24:	940000d3 	bl	8e70 <__open_2@plt>
    8b28:	2a0003f3 	mov	w19, w0
    8b2c:	37f801c0 	tbnz	w0, #31, 8b64 <__libc_init@plt-0x9c>
    8b30:	910003e1 	mov	x1, sp
    8b34:	2a1303e0 	mov	w0, w19
    8b38:	52800282 	mov	w2, #0x14                  	// #20
    8b3c:	940000e9 	bl	8ee0 <read@plt>
    8b40:	aa0003f4 	mov	x20, x0
    8b44:	2a1303e0 	mov	w0, w19
    8b48:	940000d2 	bl	8e90 <close@plt>
    8b4c:	3100069f 	cmn	w20, #0x1
    8b50:	540000a0 	b.eq	8b64 <__libc_init@plt-0x9c>  // b.none
    8b54:	910003e0 	mov	x0, sp
    8b58:	940000e6 	bl	8ef0 <atoi@plt>
    8b5c:	2a0003f3 	mov	w19, w0
    8b60:	1400000d 	b	8b94 <__libc_init@plt-0x6c>
    8b64:	f0ffffc1 	adrp	x1, 3000 <__libc_init@plt-0x5c00>
    8b68:	912d5421 	add	x1, x1, #0xb55
    8b6c:	f0ffffc2 	adrp	x2, 3000 <__libc_init@plt-0x5c00>
    8b70:	9128d042 	add	x2, x2, #0xa34
    8b74:	f0ffffc3 	adrp	x3, 3000 <__libc_init@plt-0x5c00>
    8b78:	912d3063 	add	x3, x3, #0xb4c
    8b7c:	528000c0 	mov	w0, #0x6                   	// #6
    8b80:	2a1303e4 	mov	w4, w19
    8b84:	9400003b 	bl	8c70 <__android_log_print@plt>
    8b88:	940000d2 	bl	8ed0 <__errno@plt>
    8b8c:	b9400008 	ldr	w8, [x0]
    8b90:	4b0803f3 	neg	w19, w8
    8b94:	d0000000 	adrp	x0, a000 <vsnprintf@plt+0x1100>
    8b98:	913cf000 	add	x0, x0, #0xf3c
    8b9c:	9400006d 	bl	8d50 <pthread_mutex_unlock@plt>
    8ba0:	14000004 	b	8bb0 <__libc_init@plt-0x50>
    8ba4:	940000cb 	bl	8ed0 <__errno@plt>
    8ba8:	b9400008 	ldr	w8, [x0]
    8bac:	4b0803f3 	neg	w19, w8
    8bb0:	f94016a8 	ldr	x8, [x21, #40]
    8bb4:	f85f83a9 	ldur	x9, [x29, #-8]
    8bb8:	eb09011f 	cmp	x8, x9
    8bbc:	540000e1 	b.ne	8bd8 <__libc_init@plt-0x28>  // b.any
    8bc0:	2a1303e0 	mov	w0, w19
    8bc4:	a9444ff4 	ldp	x20, x19, [sp, #64]
    8bc8:	f9401bf5 	ldr	x21, [sp, #48]
    8bcc:	a9427bfd 	ldp	x29, x30, [sp, #32]
    8bd0:	910143ff 	add	sp, sp, #0x50
    8bd4:	d65f03c0 	ret
    8bd8:	94000046 	bl	8cf0 <__stack_chk_fail@plt>

Disassembly of section .plt:

0000000000008be0 <__libc_init@plt-0x20>:
    8be0:	a9bf7bf0 	stp	x16, x30, [sp, #-16]!
    8be4:	b0000010 	adrp	x16, 9000 <vsnprintf@plt+0x100>
    8be8:	f9459a11 	ldr	x17, [x16, #2864]
    8bec:	912cc210 	add	x16, x16, #0xb30
    8bf0:	d61f0220 	br	x17
    8bf4:	d503201f 	nop
    8bf8:	d503201f 	nop
    8bfc:	d503201f 	nop

0000000000008c00 <__libc_init@plt>:
    8c00:	b0000010 	adrp	x16, 9000 <vsnprintf@plt+0x100>
    8c04:	f9459e11 	ldr	x17, [x16, #2872]
    8c08:	912ce210 	add	x16, x16, #0xb38
    8c0c:	d61f0220 	br	x17

0000000000008c10 <_ZN7android8hardware22configureRpcThreadpoolEmb@plt>:
    8c10:	b0000010 	adrp	x16, 9000 <vsnprintf@plt+0x100>
    8c14:	f945a211 	ldr	x17, [x16, #2880]
    8c18:	912d0210 	add	x16, x16, #0xb40
    8c1c:	d61f0220 	br	x17

0000000000008c20 <_Znwm@plt>:
    8c20:	b0000010 	adrp	x16, 9000 <vsnprintf@plt+0x100>
    8c24:	f945a611 	ldr	x17, [x16, #2888]
    8c28:	912d2210 	add	x16, x16, #0xb48
    8c2c:	d61f0220 	br	x17

0000000000008c30 <_ZN7android23sp_report_stack_pointerEv@plt>:
    8c30:	b0000010 	adrp	x16, 9000 <vsnprintf@plt+0x100>
    8c34:	f945aa11 	ldr	x17, [x16, #2896]
    8c38:	912d4210 	add	x16, x16, #0xb50
    8c3c:	d61f0220 	br	x17

0000000000008c40 <_ZNK7android7RefBase9incStrongEPKv@plt>:
    8c40:	b0000010 	adrp	x16, 9000 <vsnprintf@plt+0x100>
    8c44:	f945ae11 	ldr	x17, [x16, #2904]
    8c48:	912d6210 	add	x16, x16, #0xb58
    8c4c:	d61f0220 	br	x17

0000000000008c50 <_ZN7android8hardware8ipcamera4V1_023ICameraRotateController17registerAsServiceERKNSt3__112basic_stringIcNS4_11char_traitsIcEENS4_9allocatorIcEEEE@plt>:
    8c50:	b0000010 	adrp	x16, 9000 <vsnprintf@plt+0x100>
    8c54:	f945b211 	ldr	x17, [x16, #2912]
    8c58:	912d8210 	add	x16, x16, #0xb60
    8c5c:	d61f0220 	br	x17

0000000000008c60 <_ZdlPv@plt>:
    8c60:	b0000010 	adrp	x16, 9000 <vsnprintf@plt+0x100>
    8c64:	f945b611 	ldr	x17, [x16, #2920]
    8c68:	912da210 	add	x16, x16, #0xb68
    8c6c:	d61f0220 	br	x17

0000000000008c70 <__android_log_print@plt>:
    8c70:	b0000010 	adrp	x16, 9000 <vsnprintf@plt+0x100>
    8c74:	f945ba11 	ldr	x17, [x16, #2928]
    8c78:	912dc210 	add	x16, x16, #0xb70
    8c7c:	d61f0220 	br	x17

0000000000008c80 <_ZN7android8hardware8ipcamera4V1_023ICameraScenesController17registerAsServiceERKNSt3__112basic_stringIcNS4_11char_traitsIcEENS4_9allocatorIcEEEE@plt>:
    8c80:	b0000010 	adrp	x16, 9000 <vsnprintf@plt+0x100>
    8c84:	f945be11 	ldr	x17, [x16, #2936]
    8c88:	912de210 	add	x16, x16, #0xb78
    8c8c:	d61f0220 	br	x17

0000000000008c90 <_ZN7android8hardware8ipcamera4V1_016IIrcutController17registerAsServiceERKNSt3__112basic_stringIcNS4_11char_traitsIcEENS4_9allocatorIcEEEE@plt>:
    8c90:	b0000010 	adrp	x16, 9000 <vsnprintf@plt+0x100>
    8c94:	f945c211 	ldr	x17, [x16, #2944]
    8c98:	912e0210 	add	x16, x16, #0xb80
    8c9c:	d61f0220 	br	x17

0000000000008ca0 <_ZN7android7RefBaseC2Ev@plt>:
    8ca0:	b0000010 	adrp	x16, 9000 <vsnprintf@plt+0x100>
    8ca4:	f945c611 	ldr	x17, [x16, #2952]
    8ca8:	912e2210 	add	x16, x16, #0xb88
    8cac:	d61f0220 	br	x17

0000000000008cb0 <_ZN7android8hardware8ipcamera4V1_014ILedController17registerAsServiceERKNSt3__112basic_stringIcNS4_11char_traitsIcEENS4_9allocatorIcEEEE@plt>:
    8cb0:	b0000010 	adrp	x16, 9000 <vsnprintf@plt+0x100>
    8cb4:	f945ca11 	ldr	x17, [x16, #2960]
    8cb8:	912e4210 	add	x16, x16, #0xb90
    8cbc:	d61f0220 	br	x17

0000000000008cc0 <_ZN7android8hardware8ipcamera4V1_017ISensorController17registerAsServiceERKNSt3__112basic_stringIcNS4_11char_traitsIcEENS4_9allocatorIcEEEE@plt>:
    8cc0:	b0000010 	adrp	x16, 9000 <vsnprintf@plt+0x100>
    8cc4:	f945ce11 	ldr	x17, [x16, #2968]
    8cc8:	912e6210 	add	x16, x16, #0xb98
    8ccc:	d61f0220 	br	x17

0000000000008cd0 <_ZN7android8hardware17joinRpcThreadpoolEv@plt>:
    8cd0:	b0000010 	adrp	x16, 9000 <vsnprintf@plt+0x100>
    8cd4:	f945d211 	ldr	x17, [x16, #2976]
    8cd8:	912e8210 	add	x16, x16, #0xba0
    8cdc:	d61f0220 	br	x17

0000000000008ce0 <_ZNK7android7RefBase9decStrongEPKv@plt>:
    8ce0:	b0000010 	adrp	x16, 9000 <vsnprintf@plt+0x100>
    8ce4:	f945d611 	ldr	x17, [x16, #2984]
    8ce8:	912ea210 	add	x16, x16, #0xba8
    8cec:	d61f0220 	br	x17

0000000000008cf0 <__stack_chk_fail@plt>:
    8cf0:	b0000010 	adrp	x16, 9000 <vsnprintf@plt+0x100>
    8cf4:	f945da11 	ldr	x17, [x16, #2992]
    8cf8:	912ec210 	add	x16, x16, #0xbb0
    8cfc:	d61f0220 	br	x17

0000000000008d00 <_ZN7android7RefBaseD2Ev@plt>:
    8d00:	b0000010 	adrp	x16, 9000 <vsnprintf@plt+0x100>
    8d04:	f945de11 	ldr	x17, [x16, #3000]
    8d08:	912ee210 	add	x16, x16, #0xbb8
    8d0c:	d61f0220 	br	x17

0000000000008d10 <usleep@plt>:
    8d10:	b0000010 	adrp	x16, 9000 <vsnprintf@plt+0x100>
    8d14:	f945e211 	ldr	x17, [x16, #3008]
    8d18:	912f0210 	add	x16, x16, #0xbc0
    8d1c:	d61f0220 	br	x17

0000000000008d20 <property_set@plt>:
    8d20:	b0000010 	adrp	x16, 9000 <vsnprintf@plt+0x100>
    8d24:	f945e611 	ldr	x17, [x16, #3016]
    8d28:	912f2210 	add	x16, x16, #0xbc8
    8d2c:	d61f0220 	br	x17

0000000000008d30 <pthread_mutex_destroy@plt>:
    8d30:	b0000010 	adrp	x16, 9000 <vsnprintf@plt+0x100>
    8d34:	f945ea11 	ldr	x17, [x16, #3024]
    8d38:	912f4210 	add	x16, x16, #0xbd0
    8d3c:	d61f0220 	br	x17

0000000000008d40 <pthread_mutex_lock@plt>:
    8d40:	b0000010 	adrp	x16, 9000 <vsnprintf@plt+0x100>
    8d44:	f945ee11 	ldr	x17, [x16, #3032]
    8d48:	912f6210 	add	x16, x16, #0xbd8
    8d4c:	d61f0220 	br	x17

0000000000008d50 <pthread_mutex_unlock@plt>:
    8d50:	b0000010 	adrp	x16, 9000 <vsnprintf@plt+0x100>
    8d54:	f945f211 	ldr	x17, [x16, #3040]
    8d58:	912f8210 	add	x16, x16, #0xbe0
    8d5c:	d61f0220 	br	x17

0000000000008d60 <prctl@plt>:
    8d60:	b0000010 	adrp	x16, 9000 <vsnprintf@plt+0x100>
    8d64:	f945f611 	ldr	x17, [x16, #3048]
    8d68:	912fa210 	add	x16, x16, #0xbe8
    8d6c:	d61f0220 	br	x17

0000000000008d70 <_ZN7android8hardware7details13return_statusD2Ev@plt>:
    8d70:	b0000010 	adrp	x16, 9000 <vsnprintf@plt+0x100>
    8d74:	f945fa11 	ldr	x17, [x16, #3056]
    8d78:	912fc210 	add	x16, x16, #0xbf0
    8d7c:	d61f0220 	br	x17

0000000000008d80 <_ZNK7android8hardware7details13return_status16onValueRetrievalEv@plt>:
    8d80:	b0000010 	adrp	x16, 9000 <vsnprintf@plt+0x100>
    8d84:	f945fe11 	ldr	x17, [x16, #3064]
    8d88:	912fe210 	add	x16, x16, #0xbf8
    8d8c:	d61f0220 	br	x17

0000000000008d90 <clock_gettime@plt>:
    8d90:	b0000010 	adrp	x16, 9000 <vsnprintf@plt+0x100>
    8d94:	f9460211 	ldr	x17, [x16, #3072]
    8d98:	91300210 	add	x16, x16, #0xc00
    8d9c:	d61f0220 	br	x17

0000000000008da0 <sem_timedwait@plt>:
    8da0:	b0000010 	adrp	x16, 9000 <vsnprintf@plt+0x100>
    8da4:	f9460611 	ldr	x17, [x16, #3080]
    8da8:	91302210 	add	x16, x16, #0xc08
    8dac:	d61f0220 	br	x17

0000000000008db0 <_ZN7android14sp_report_raceEv@plt>:
    8db0:	b0000010 	adrp	x16, 9000 <vsnprintf@plt+0x100>
    8db4:	f9460a11 	ldr	x17, [x16, #3088]
    8db8:	91304210 	add	x16, x16, #0xc10
    8dbc:	d61f0220 	br	x17

0000000000008dc0 <sem_init@plt>:
    8dc0:	b0000010 	adrp	x16, 9000 <vsnprintf@plt+0x100>
    8dc4:	f9460e11 	ldr	x17, [x16, #3096]
    8dc8:	91306210 	add	x16, x16, #0xc18
    8dcc:	d61f0220 	br	x17

0000000000008dd0 <pthread_create@plt>:
    8dd0:	b0000010 	adrp	x16, 9000 <vsnprintf@plt+0x100>
    8dd4:	f9461211 	ldr	x17, [x16, #3104]
    8dd8:	91308210 	add	x16, x16, #0xc20
    8ddc:	d61f0220 	br	x17

0000000000008de0 <pthread_detach@plt>:
    8de0:	b0000010 	adrp	x16, 9000 <vsnprintf@plt+0x100>
    8de4:	f9461611 	ldr	x17, [x16, #3112]
    8de8:	9130a210 	add	x16, x16, #0xc28
    8dec:	d61f0220 	br	x17

0000000000008df0 <sem_destroy@plt>:
    8df0:	b0000010 	adrp	x16, 9000 <vsnprintf@plt+0x100>
    8df4:	f9461a11 	ldr	x17, [x16, #3120]
    8df8:	9130c210 	add	x16, x16, #0xc30
    8dfc:	d61f0220 	br	x17

0000000000008e00 <_ZN7android8hardware11hidl_stringC1EPKc@plt>:
    8e00:	b0000010 	adrp	x16, 9000 <vsnprintf@plt+0x100>
    8e04:	f9461e11 	ldr	x17, [x16, #3128]
    8e08:	9130e210 	add	x16, x16, #0xc38
    8e0c:	d61f0220 	br	x17

0000000000008e10 <_ZN7android8hardware11hidl_stringD1Ev@plt>:
    8e10:	b0000010 	adrp	x16, 9000 <vsnprintf@plt+0x100>
    8e14:	f9462211 	ldr	x17, [x16, #3136]
    8e18:	91310210 	add	x16, x16, #0xc40
    8e1c:	d61f0220 	br	x17

0000000000008e20 <sem_post@plt>:
    8e20:	b0000010 	adrp	x16, 9000 <vsnprintf@plt+0x100>
    8e24:	f9462611 	ldr	x17, [x16, #3144]
    8e28:	91312210 	add	x16, x16, #0xc48
    8e2c:	d61f0220 	br	x17

0000000000008e30 <abort@plt>:
    8e30:	b0000010 	adrp	x16, 9000 <vsnprintf@plt+0x100>
    8e34:	f9462a11 	ldr	x17, [x16, #3152]
    8e38:	91314210 	add	x16, x16, #0xc50
    8e3c:	d61f0220 	br	x17

0000000000008e40 <memmove@plt>:
    8e40:	b0000010 	adrp	x16, 9000 <vsnprintf@plt+0x100>
    8e44:	f9462e11 	ldr	x17, [x16, #3160]
    8e48:	91316210 	add	x16, x16, #0xc58
    8e4c:	d61f0220 	br	x17

0000000000008e50 <__cxa_atexit@plt>:
    8e50:	b0000010 	adrp	x16, 9000 <vsnprintf@plt+0x100>
    8e54:	f9463211 	ldr	x17, [x16, #3168]
    8e58:	91318210 	add	x16, x16, #0xc60
    8e5c:	d61f0220 	br	x17

0000000000008e60 <__strncpy_chk2@plt>:
    8e60:	b0000010 	adrp	x16, 9000 <vsnprintf@plt+0x100>
    8e64:	f9463611 	ldr	x17, [x16, #3176]
    8e68:	9131a210 	add	x16, x16, #0xc68
    8e6c:	d61f0220 	br	x17

0000000000008e70 <__open_2@plt>:
    8e70:	b0000010 	adrp	x16, 9000 <vsnprintf@plt+0x100>
    8e74:	f9463a11 	ldr	x17, [x16, #3184]
    8e78:	9131c210 	add	x16, x16, #0xc70
    8e7c:	d61f0220 	br	x17

0000000000008e80 <ioctl@plt>:
    8e80:	b0000010 	adrp	x16, 9000 <vsnprintf@plt+0x100>
    8e84:	f9463e11 	ldr	x17, [x16, #3192]
    8e88:	9131e210 	add	x16, x16, #0xc78
    8e8c:	d61f0220 	br	x17

0000000000008e90 <close@plt>:
    8e90:	b0000010 	adrp	x16, 9000 <vsnprintf@plt+0x100>
    8e94:	f9464211 	ldr	x17, [x16, #3200]
    8e98:	91320210 	add	x16, x16, #0xc80
    8e9c:	d61f0220 	br	x17

0000000000008ea0 <write@plt>:
    8ea0:	b0000010 	adrp	x16, 9000 <vsnprintf@plt+0x100>
    8ea4:	f9464611 	ldr	x17, [x16, #3208]
    8ea8:	91322210 	add	x16, x16, #0xc88
    8eac:	d61f0220 	br	x17

0000000000008eb0 <access@plt>:
    8eb0:	b0000010 	adrp	x16, 9000 <vsnprintf@plt+0x100>
    8eb4:	f9464a11 	ldr	x17, [x16, #3216]
    8eb8:	91324210 	add	x16, x16, #0xc90
    8ebc:	d61f0220 	br	x17

0000000000008ec0 <__write_chk@plt>:
    8ec0:	b0000010 	adrp	x16, 9000 <vsnprintf@plt+0x100>
    8ec4:	f9464e11 	ldr	x17, [x16, #3224]
    8ec8:	91326210 	add	x16, x16, #0xc98
    8ecc:	d61f0220 	br	x17

0000000000008ed0 <__errno@plt>:
    8ed0:	b0000010 	adrp	x16, 9000 <vsnprintf@plt+0x100>
    8ed4:	f9465211 	ldr	x17, [x16, #3232]
    8ed8:	91328210 	add	x16, x16, #0xca0
    8edc:	d61f0220 	br	x17

0000000000008ee0 <read@plt>:
    8ee0:	b0000010 	adrp	x16, 9000 <vsnprintf@plt+0x100>
    8ee4:	f9465611 	ldr	x17, [x16, #3240]
    8ee8:	9132a210 	add	x16, x16, #0xca8
    8eec:	d61f0220 	br	x17

0000000000008ef0 <atoi@plt>:
    8ef0:	b0000010 	adrp	x16, 9000 <vsnprintf@plt+0x100>
    8ef4:	f9465a11 	ldr	x17, [x16, #3248]
    8ef8:	9132c210 	add	x16, x16, #0xcb0
    8efc:	d61f0220 	br	x17

0000000000008f00 <vsnprintf@plt>:
    8f00:	b0000010 	adrp	x16, 9000 <vsnprintf@plt+0x100>
    8f04:	f9465e11 	ldr	x17, [x16, #3256]
    8f08:	9132e210 	add	x16, x16, #0xcb8
    8f0c:	d61f0220 	br	x17
