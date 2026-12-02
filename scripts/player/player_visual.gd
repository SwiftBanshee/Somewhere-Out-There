class_name PlayerVisual
extends CharacterVisual
## The player's body animation: reads the Player's state and passes it to the
## shared CharacterVisual animation code.

func animate(player: Player, delta: float) -> void:
	animate_state(player.get_horizontal_speed(), player.sprint_speed, player.is_on_floor(),
		player.state == Player.State.SITTING, player.is_swimming(), player.interactor.is_carrying(), delta)
