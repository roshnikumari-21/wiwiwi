extends Node
## Global signal bus: anything that other scenes or services care about is announced here.
## Senders don't know who listens (HUD, level, achievements, sounds…), so pieces stay independent.

signal coin_collected
signal yarn_collected
signal hearts_changed(hearts: int)
signal player_hurt                     ## a hazard or enemy touched the cat
signal player_fell_in_water
signal enemy_stomped
signal yarn_balls_changed(count: int)    ## throwable yarn balls she carries (0..GameState.MAX_YARN_BALLS)
signal energy_changed(energy: float)   ## 0..1
signal air_changed(air: float, in_water: bool)   ## World 9: her bubble helmet's air, 0..1
signal milk_drunk
signal checkpoint_reached(respawn_position: Vector2)
signal level_completed(stars: int, coins: int, coin_total: int, has_yarn: bool)
signal level_failed
