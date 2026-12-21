package pallankuzhi

import (
	"strconv"

	"gno.land/p/nt/ufmt/v0"
)

// Render is called by gnoweb. Empty path shows the home page;
// a number (for example ":0" in the URL) shows that game.
func Render(path string) string {
	if path == "" {
		return renderHome()
	}
	id, err := strconv.Atoi(path)
	if err != nil || id < 0 || id >= len(games) {
		return "# Pallankuzhi\n\nGame not found.\n"
	}
	return renderGame(id)
}

func statusText(g *Game) string {
	switch g.status {
	case statusWaiting:
		return "waiting for Player 2"
	case statusActive:
		return "in progress"
	}
	return "finished"
}

func renderHome() string {
	out := "# Pallankuzhi\n\n"
	out += "An ancient Tamil mancala game, played fully on-chain.\n\n"
	out += "## How to play\n\n"
	out += "1. Call `NewGame` to open a game. You are Player 1.\n"
	out += "2. A friend calls `JoinGame` with the game id.\n"
	out += "3. Take turns calling `Play` with a pit number from 1 to 7.\n"
	out += "4. Seeds are sown one per pit. If the next pit has seeds, you keep sowing. If it is empty, you capture the pit after it.\n"
	out += "5. The game ends when a player has no seeds to move. Most seeds wins.\n\n"
	out += "## Games\n\n"
	if len(games) == 0 {
		out += "No games yet.\n"
		return out
	}
	for i, g := range games {
		out += ufmt.Sprintf("- Game %d: %s (open this page with path `%d`)\n", i, statusText(g), i)
	}
	return out
}

func renderGame(id int) string {
	g := games[id]
	out := ufmt.Sprintf("# Pallankuzhi - Game %d\n\n", id)
	out += "**Status:** " + statusText(g) + "\n\n"
	out += "**Player 1:** " + g.player[0].String() + " (score " + strconv.Itoa(g.score[0]) + ")\n\n"
	if g.status != statusWaiting {
		out += "**Player 2:** " + g.player[1].String() + " (score " + strconv.Itoa(g.score[1]) + ")\n\n"
	}

	out += "| | 7 | 6 | 5 | 4 | 3 | 2 | 1 |\n"
	out += "|---|---|---|---|---|---|---|---|\n"
	out += "| **Player 2** |"
	for i := totalPits - 1; i >= pitsPerSide; i-- {
		out += " " + strconv.Itoa(g.board[i]) + " |"
	}
	out += "\n| | **1** | **2** | **3** | **4** | **5** | **6** | **7** |\n"
	out += "| **Player 1** |"
	for i := 0; i < pitsPerSide; i++ {
		out += " " + strconv.Itoa(g.board[i]) + " |"
	}
	out += "\n\n"

	switch g.status {
	case statusActive:
		out += "**Turn:** Player " + strconv.Itoa(g.turn+1) + "\n"
	case statusFinished:
		w := winner(g)
		if w < 0 {
			out += "**Result:** tie\n"
		} else {
			out += "**Winner:** Player " + strconv.Itoa(w+1) + "\n"
		}
	}
	return out
}
