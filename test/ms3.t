Hints leave the board and move count alone, including after moving and undoing.

  $ printf 'hdhuhrhq' | ../bin/main.exe ../levels/demo.txt hints.save | grep -E 'Moves:|Hint:|Par:'
  Moves: 0
  Par: 20 | Saved best: none
  Moves: 0
  Par: 20 | Saved best: none
  Hint: S (down).
  Moves: 1
  Par: 20 | Saved best: none
  Moves: 1
  Par: 20 | Saved best: none
  Hint: A (left).
  Moves: 0
  Par: 20 | Saved best: none
  Moves: 0
  Par: 20 | Saved best: none
  Hint: S (down).
  Moves: 0
  Par: 20 | Saved best: none
  Moves: 0
  Par: 20 | Saved best: none
  Hint: S (down).

  $ printf 'hq' | ../bin/main.exe --generate medium 42 generated.save | grep -E '^(Difficulty|Hint:|Goodbye!)' | sed -E 's/^Hint: [WASD] .*/Hint: move/'
  Difficulty: medium | Seed: 42
  Difficulty: medium | Seed: 42
  Difficulty: medium | Seed: 42
  Hint: move
  Goodbye!

  $ printf 'g\nwrong\neasy\nwrong\n-42\nq' | ../bin/main.exe | grep -E 'Difficulty|Seed|Goodbye'
  Play generated or handwritten? (g/f): Difficulty (easy/medium/hard): Choose easy, medium, or hard.
  Difficulty (easy/medium/hard): Seed (integer): Enter an integer seed.
  Seed (integer): Difficulty: easy | Seed: -42
  Difficulty: easy | Seed: -42
  Goodbye!

A real generated seed completes at par and reloads its generated score ID.

  $ printf 'sssdwwdddsssddsssdsdddwwwwwwd' | ../bin/main.exe --generate medium 42 seeded-best.save | grep -E 'You escaped|Best:'
  You escaped in 29 moves!
  Best: 29 moves
  $ cat seeded-best.save
  escape-room-save 1
  best generated-v1-medium-42 29
  $ printf 'q' | ../bin/main.exe --generate medium 42 seeded-best.save | grep 'Par:'
  Par: 29 | Saved best: 29

  $ ../bin/main.exe --generate easy invalid
  Seed must be an integer.
  [1]

A corrupt save is preserved and does not prevent completing a level.

  $ echo 'do not overwrite' > corrupt.save
  $ printf 'ssssddwwssdddwwwddss' | ../bin/main.exe ../levels/demo.txt corrupt.save 2>&1 | grep -E 'Could not load|You can still|You escaped|Par:|Best:|not saved' | tail -5
  Par: 20 | Saved best: none
  Par: 20 | Saved best: none
  You escaped in 20 moves!
  Best: 20 moves
  Best score was not saved because the save file could not be loaded.
  $ cat corrupt.save
  do not overwrite

  $ printf 'ssssddwwssdddwwwddss' | ../bin/main.exe ../levels/demo.txt missing-directory/run.save 2>&1 | grep -E 'You escaped|Could not save' | sed 's/: missing-directory.*$/: (path unavailable)/'
  You escaped in 20 moves!
  Could not save best score: cannot access save file: (path unavailable)

  $ printf 'q' | ../bin/main.exe ../levels/demo.txt hints.save | grep 'Saved best' | head -1
  Par: 20 | Saved best: none

  $ printf 'ssssddwwssdddwwwddss' | ../bin/main.exe ../levels/demo.txt best.save | grep -E 'You escaped|Best:'
  You escaped in 20 moves!
  Best: 20 moves
  $ printf 'q' | ../bin/main.exe ../levels/demo.txt best.save | grep 'Saved best'
  Par: 20 | Saved best: 20

  $ printf 'q' | ../bin/main.exe ../levels/demo.txt corrupt.save 2>&1 | grep -E 'Could not load|You can still'
  Could not load scores: save file is damaged (line 1): this is not an escape room save file
  You can still play; scores will not be saved to this file.

Unsolvable handwritten levels explain why no hint or par is available.

  $ printf 'name: trapped\nmap:\n#####\n#@#E#\n#####\n' > trapped.txt
  $ printf 'hq' | ../bin/main.exe trapped.txt trapped.save 2>&1 | grep -E 'unsolvable|No solution'
  This level is unsolvable. Hints and par are unavailable.
  Par: unavailable (unsolvable) | Saved best: none
  Par: unavailable (unsolvable) | Saved best: none
  No solution from this state. Undo or restart to try again.
