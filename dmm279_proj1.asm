# Domenic Maritato
# DMM279

.include "display_2254_0205.asm"
.include "proj1_constants.asm"
.include "proj1_graphics.asm"
.include "proj1_levels.asm"
.include "proj1_nesfont.asm"
.include "proj1_sincos.asm"

.data
	debug_framemode: .word 0
	game_over:       .word 0

	paddle_x:        .word 0
	.eqv PADDLE_Y 10000

	ball_y:          .word 0
	ball_x:          .word 0
	ball_old_y:      .word 0
	ball_old_x:      .word 0
	ball_vx:         .word 0
	ball_vy:         .word 0

	ball_state:      .word STATE_ON_PADDLE

	blocks: .byte
		# feel free to change these for testing.
		0 0 0 0 0 0 0 1
		0 0 0 0 0 0 0 1
		0 0 0 0 0 0 0 1
		1 1 1 1 1 1 1 1
		1 0 0 0 0 0 0 1
		1 0 0 0 0 0 0 1
		1 0 0 0 0 0 0 1
		1 1 1 1 1 1 1 1
		1 0 0 0 0 0 0 1
		1 0 0 0 0 0 0 1
.text

.globl main
main:
	# initialize display
	li  a0, 15 # ms/frame
	li  a1, 1  # enable framebuffer
	li  a2, 1  # enable tilemap
	jal display_init

	jal load_graphics

	# change this to whatever color you want for the background.
	# alternatively, draw something on the framebuffer if you want
	# something more interesting than a plain color background!
	li t0, 0x335577
	sw t0, display_palette_ram

	# uncomment these lines to load another level.
	# change the la line to one of the levels from proj1_levels.asm.
	#la  a0, test_level
	#jal load_blocks

	jal draw_blocks

	_loop:
		jal update_paddle
		jal update_ball

		jal draw_paddle
		jal draw_ball
		jal draw_hud

		jal display_finish_frame

		# comment this out to disable the single-frame stepping mode.
		jal debug_do_framemode

		jal display_clear_auto_sprites
		jal display_clear_text_sprites
	lw t0, game_over
	beq t0, 0, _loop

	jal show_game_over_message
	# exit
	li v0, 10
	syscall

#-----------------------------------------

load_graphics:
push ra
	jal load_game_graphics
	jal load_nes_font_sprite

	# text sprites will be 0-63 (so they're on top)
	li a0, 0
	li a1, 64
	jal display_set_text_sprites

	# normal sprites will be 64-255
	li a0, 64
	li a1, 255
	jal display_set_auto_sprites
pop ra
jr ra

#-----------------------------------------

# you can absolutely change this function to show whatever you want.
show_game_over_message:
push ra
	li a0, 2
	li a1, 60
	lstr a2, "congratulations!"
	jal display_draw_text_sprites

	jal display_finish_frame
pop ra
jr ra

#-----------------------------------------
debug_do_framemode:
push ra
	lw t0, debug_framemode
	beq t0, 0, _normal
		_wait:
			jal display_finish_frame
			display_is_key_pressed t0, KEY_R
			beq t0, 0, _endif_r
				sw zero, debug_framemode
				j _endif
			_endif_r:
		display_is_key_pressed t0, KEY_F
		beq t0, 0, _wait
	j _endif
	_normal:
		display_is_key_pressed t0, KEY_R
		beq t0, 0, _endif
			li t0, 1
			sw t0, debug_framemode
			j _wait
	_endif:
pop ra
jr ra

#------------------------------------------------------------------------------------------------
# Blocks
#------------------------------------------------------------------------------------------------

# a0 = address of level data
load_blocks:
push ra
	li t0, 0
	_loop:
		lb t1, (a0)
		sb t1, blocks(t0)
		add a0, a0, 1
	add t0, t0, 1
	blt t0, N_BLOCKS, _loop

	# then draw em
	jal draw_blocks
pop ra
jr ra

#------------------------------------------------------------------------------------------------
# Paddle
#------------------------------------------------------------------------------------------------

update_paddle:
push ra
	lw t0, display_mouse_x
	blt t0, 0, end_paddle
	
	mul t0, t0, SCALE

	li t1, PADDLE_MIN_X
	blt t0, t1, set_min_x
	li t1, PADDLE_MAX_X
	bgt t0, t1, set_max_x
	j set_paddle_x

set_min_x:
	li t0, PADDLE_MIN_X
	j set_paddle_x

set_max_x:
	li t0, PADDLE_MAX_X

set_paddle_x:
	sw t0, paddle_x

	end_paddle:
	pop ra
	jr ra

#------------------------------------------------------------------------------------------------
# Ball
#------------------------------------------------------------------------------------------------

update_ball:
	push	ra
	lw t0, ball_state
	li t1, STATE_ON_PADDLE
	beq t0, t1, ball_on_paddle
	li t1, STATE_MOVING
	beq t0, t1, ball_moving
	
	j end_update_ball

ball_on_paddle:
	lw t0, paddle_x
	sw t0, ball_x
	li t1, PADDLE_Y
	sub t1, t1, BALL_HALFHEIGHT
	sw t1, ball_y

	sw zero, ball_vx
	sw zero, ball_vy

	lw t0, display_mouse_pressed
	srl t0, t0, 0
	beqz t0, end_update_ball

	li t0, STATE_MOVING
	sw t0, ball_state
	li t0, BALL_INITIAL_VX
	sw t0, ball_vx
	li t0, BALL_INITIAL_VY
	sw t0, ball_vy

	j end_update_ball

ball_moving:
	lw t0, ball_x
	sw t0, ball_old_x
	lw t0, ball_y
	sw t0, ball_old_y

	lw t0, ball_x
	lw t1, ball_vx
	add t0, t0, t1
	sw t0, ball_x
		
	jal ball_check_lr

	lw t0, ball_y
	lw t1, ball_vy
	add t0, t0, t1
	sw t0, ball_y

	jal ball_check_ud
	jal ball_check_paddle

	jal ball_check_paddle
	beqz	v0, no_paddle_collision
	lw t0, ball_vy
	neg t0, t0
	sw t0, ball_vy
	no_paddle_collision:

end_update_ball:
	pop ra
	jr ra

#-----------------------------------------

ball_check_lr:
push ra
	lw t0, ball_x
	li t1, BALL_MIN_X
	blt t0, t1, bounce_horiz
	li t1, BALL_MAX_X
	bgt t0, t1, bounce_horiz
	
	jal ball_get_block_lr
	beq v0, BLOCK_EMPTY, end_ball_check_lr
	
	move a0, v1
	jal destroy_block
	j bounce_horiz
	
bounce_horiz:
	lw t0, ball_old_x
	sw t0, ball_x
	lw t0, ball_vx
	sub t0, zero, t0
	sw t0, ball_vx
	
end_ball_check_lr:
pop ra
jr ra

#-----------------------------------------

ball_check_ud:
push ra
	lw t0, ball_y
	li t1, BALL_MIN_Y
	blt t0, t1, bounce_vert
	li t1, BALL_MAX_Y
	bgt t0, t1, kill_ball
	
	jal ball_get_block_ud
	beq v0, BLOCK_EMPTY, end_ball_check_ud
	
	move a0, v1
	jal destroy_block
	j bounce_vert
	
bounce_vert:
	lw t0, ball_old_y
	sw t0, ball_y
	lw t0, ball_vy
	sub t0, zero, t0
	sw t0, ball_vy
	
	j end_ball_check_ud
	
kill_ball:
	li t0, STATE_ON_PADDLE
	sw t0, ball_state
	
end_ball_check_ud:
pop ra
jr ra

#-----------------------------------------

ball_check_paddle:
push ra
	li v0, 0

	lw t0, ball_vy
	bltz t0, not_hitting
	
	lw t0, ball_y
	li t1, PADDLE_Y
	bgt t0, t1, not_hitting

	li t1, PADDLE_Y
	sub t1, t1, BALL_HALFHEIGHT
	ble t0, t1, not_hitting

	lw t0, ball_x
	lw t1, paddle_x
	sub t1, t1, PADDLE_HALFWIDTH
	blt t0, t1, not_hitting

	lw t1, paddle_x
	add t1, t1, PADDLE_HALFWIDTH
	bgt t0, t1, not_hitting

	li v0, 1
	
	jal ball_bounce_paddle
	j end_ball_check_paddle

not_hitting:
	li v0, 0

end_ball_check_paddle:
pop ra
jr ra

#------------------------------------------------------------------------------------------------
# Drawing
#------------------------------------------------------------------------------------------------

draw_blocks:
	push	ra
	push	s0
	push	s1
	push	s2

	li s0, 0

row_loop:
	bge s0, BLOCK_ROWS, end_row_loop
	li s1, 0

column_loop:
	bge s1, BLOCK_COLS, end_column_loop

	mul t2, s0, BLOCK_COLS
	add t2, t2, s1
	lb t3, blocks(t2)

	beqz	t3, empty_block

	add t4, t3, -1
	lb t5, block_palette_starts(t4)

	mul t6, s1, 2
	add t7, t6, 1

	move a0, t6
	move	a1, s0
	
	li a2, BLOCK_TILE
	
	move a3, t5
	
	jal display_set_tile

	move a0, t7
	move a1, s0
	
	li t0, BLOCK_TILE
	
	add a2, t0, 1
	move a3, t5
	jal display_set_tile

	j next_column

empty_block:
	mul t6, s1, 2
	add t7, t6, 1

	move a0, t6
	move a1, s0
	
	li a2, EMPTY_TILE
	li a3, 0
	
	jal display_set_tile

	move a0, t7
	move a1, s0
	
	li a2, EMPTY_TILE
	li a3, 0
	
	jal display_set_tile

next_column:
	add s1, s1, 1
	j column_loop

end_column_loop:
	add s0, s0, 1
	j row_loop

end_row_loop:
	pop s2
	pop s1
	pop s0
	pop ra
	jr ra
#-----------------------------------------

draw_paddle:
push ra
	lw t0, paddle_x
	li t1, PADDLE_HALFWIDTH
	li t2, 400
	li t3, SCALE
	
	sub t4, t0, t1
	div t4, t4, t3

	sub t5, t0, t2
	div t5, t5, t3

	add t6, t0, t2
	div t6, t6, t3

	li t7, PADDLE_Y
	div t7, t7, t3

	move a0, t4
	move a1, t7
	li a2, PADDLE_TILE_LEFT
	li a3, PADDLE_FLAGS
	
	jal display_draw_sprite

	move a0, t5
	move a1, t7
	li a2, PADDLE_TILE_MID
	li a3, PADDLE_FLAGS
	
	jal display_draw_sprite

	move a0, t6
	move a1, t7
	li a2, PADDLE_TILE_RIGHT
	li a3, PADDLE_FLAGS
	
	jal display_draw_sprite

	pop ra
	jr ra

#-----------------------------------------

draw_ball:
	push ra
		# Calculate ball sprite position
		lw t0, ball_x
		sub t0, t0, BALL_HALFWIDTH
		div t0, t0, SCALE

		lw t1, ball_y
		sub t1, t1, BALL_HALFHEIGHT
		div t1, t1, SCALE

		# Draw the ball sprite
		move a0, t0
		move a1, t1
		li a2, BALL_TILE
		li a3, BALL_FLAGS
		jal display_draw_sprite

	pop ra
	jr ra

#-----------------------------------------

# Block-related functions

get_block:
	push	ra
	div	t0, a0, BLOCK_W
	div	t1, a1, BLOCK_H
	mul	t2, t1, BLOCK_COLS
	add	t2, t2, t0
	li	t3, N_BLOCKS
	bge	t2, t3, out_of_bounds
	lb	v0, blocks(t2)
	move	v1, t2
	j	end_get_block
out_of_bounds:
	li	v0, BLOCK_EMPTY
	li	v1, -1
end_get_block:
	pop	ra
	jr	ra

destroy_block:
	push	ra
	li	t0, BLOCK_EMPTY
	sb	t0, blocks(a0)
	jal	draw_blocks
	jal	check_all_blocks_destroyed
	pop	ra
	jr	ra

check_all_blocks_destroyed:
	push	ra
	li	t0, 0
_loop:
	lb	t1, blocks(t0)
	bne	t1, BLOCK_EMPTY, end_check_all_blocks_destroyed
	add	t0, t0, 1
	blt	t0, N_BLOCKS, _loop
	li	t0, 1
	sw	t0, game_over
end_check_all_blocks_destroyed:
	pop	ra
	jr	ra

ball_get_block_lr:
	push	ra
	lw	t0, ball_vx
	bge	t0, zero, check_right
	lw	t0, ball_x
	sub	t0, t0, BALL_HALFWIDTH
	j	check_block_lr
check_right:
	lw	t0, ball_x
	add	t0, t0, BALL_HALFWIDTH
	sub	t0, t0, 100
check_block_lr:
	div	a0, t0, SCALE
	lw	a1, ball_y
	div	a1, a1, SCALE
	jal	get_block
	pop	ra
	jr	ra

ball_get_block_ud:
	push	ra
	lw	t0, ball_vy
	bge	t0, zero, check_bottom
	lw	t0, ball_y
	sub	t0, t0, BALL_HALFHEIGHT
	j	check_block_ud
check_bottom:
	lw	t0, ball_y
	add	t0, t0, BALL_HALFHEIGHT
	sub	t0, t0, 100
check_block_ud:
	lw	a0, ball_x
	div	a0, a0, SCALE
	div	a1, t0, SCALE
	jal	get_block
	pop	ra
	jr	ra
#-----------------------------------------

ball_bounce_paddle:
push	ra

	lw t0, ball_old_y
	sw t0, ball_y

	lw t0, ball_x
	lw t1, paddle_x
	sub t2, t0, t1
	abs t2, t2

	li t3, 75
	mul t2, t2, t3
	li t3, PADDLE_HALFWIDTH
	div t2, t2, t3

	move a0, t2
	jal sin_cos

	li t0, 14142
	mul v0, v0, t0
	li t1, -14142
	mul v1, v1, t1

	li t0, 1000000
	div v0, v0, t0
	div v1, v1, t0

	lw t0, ball_x
	lw t1, paddle_x
	bge t0, t1, skip_negate
	neg v0, v0

skip_negate:
	sw v0, ball_vx
	sw v1, ball_vy

	pop ra
	jr ra
	
draw_hud:
push ra

pop ra
jr ra
