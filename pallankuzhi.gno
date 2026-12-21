package pallankuzhi

import (
	"chain/runtime/unsafe"
)

const (
	pitsPerSide = 7
	totalPits   = 14
	seedsPerPit = 5   // starting seeds in every pit (70 in total)
	maxRelays   = 500 // safety cap so one move can never run forever

	statusWaiting  = 0
	statusActive   = 1
	statusFinished = 2
)

// Game holds the full state of one match.
// Pits 0..6 belong to Player 1, pits 7..13 to Player 2.
// Seeds are sown in increasing index order (wrapping 13 -> 0).
type Game struct {
	board  [totalPits]int
	score  [2]int
	player [2]address
	turn   int // 0 = Player 1, 1 = Player 2
	status int
}

var games []*Game

func newBoard() [totalPits]int {
	var b [totalPits]int
	for i := 0; i < totalPits; i++ {
		b[i] = seedsPerPit
	}
	return b
}

// NewGame creates a game; the caller becomes Player 1. Returns the game id.
func NewGame(_ realm) int {
	caller := unsafe.PreviousRealm().Address()
	g := &Game{board: newBoard(), status: statusWaiting}
	g.player[0] = caller
	games = append(games, g)
	return len(games) - 1
}

// JoinGame lets the caller become Player 2 of a waiting game.
// Joining your own game is allowed so one account can try the game alone.
func JoinGame(_ realm, id int) {
	g := mustGame(id)
	if g.status != statusWaiting {
		panic("game already started")
	}
	g.player[1] = unsafe.PreviousRealm().Address()
	g.status = statusActive
}

// Play sows the seeds from one of your pits. pit is 1..7, counted from
// your left as shown in Render.
func Play(_ realm, id int, pit int) {
	g := mustGame(id)
	if g.status != statusActive {
		panic("game is not active")
	}
	if unsafe.PreviousRealm().Address() != g.player[g.turn] {
		panic("not your turn")
	}
	if pit < 1 || pit > pitsPerSide {
		panic("pit must be between 1 and 7")
	}
	applyMove(g, g.turn*pitsPerSide+pit-1)
}

func mustGame(id int) *Game {
	if id < 0 || id >= len(games) {
		panic("no such game")
	}
	return games[id]
}

// applyMove runs one full turn starting from board index idx.
//
// Rules used here (edit to match your HTML version):
//  1. Pick up all seeds in the pit and sow one per pit going forward.
//  2. If the pit right after the last seed is not empty, pick up its
//     seeds and keep sowing (relay).
//  3. If that next pit is empty, capture the seeds in the pit after it
//     and the turn ends.
//  4. If the next player has no seeds on their side, the game ends and
//     each player keeps the seeds on their own side.
func applyMove(g *Game, idx int) {
	if g.board[idx] == 0 {
		panic("that pit is empty")
	}
	side := g.turn
	hand := g.board[idx]
	g.board[idx] = 0
	pos := idx

	relays := 0
	for {
		for hand > 0 {
			pos = (pos + 1) % totalPits
			g.board[pos]++
			hand--
		}
		next := (pos + 1) % totalPits
		if g.board[next] > 0 {
			hand = g.board[next]
			g.board[next] = 0
			pos = next
			relays++
			if relays > maxRelays {
				panic("move too long")
			}
			continue
		}
		capPit := (next + 1) % totalPits
		g.score[side] += g.board[capPit]
		g.board[capPit] = 0
		break
	}

	g.turn = 1 - g.turn
	finishIfDone(g)
}

// finishIfDone ends the game when the player to move has no seeds left.
func finishIfDone(g *Game) {
	start := g.turn * pitsPerSide
	for i := start; i < start+pitsPerSide; i++ {
		if g.board[i] > 0 {
			return
		}
	}
	for i := 0; i < totalPits; i++ {
		g.score[i/pitsPerSide] += g.board[i]
		g.board[i] = 0
	}
	g.status = statusFinished
}

// winner returns 0 or 1, or -1 for a tie.
func winner(g *Game) int {
	if g.score[0] > g.score[1] {
		return 0
	}
	if g.score[1] > g.score[0] {
		return 1
	}
	return -1
}
