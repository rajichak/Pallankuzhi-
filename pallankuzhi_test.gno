package pallankuzhi

import (
	"strconv"
	"strings"
	"testing"

	"gno.land/p/nt/testutils/v0"
)

func TestSowRelayAndCapture(t *testing.T) {
	g := &Game{status: statusActive}
	g.board[0] = 1
	g.board[2] = 4
	g.board[8] = 3
	g.board[13] = 2

	applyMove(g, 0)

	// Sow 1 seed into pit 1, relay pit 2 (4 seeds) into pits 3..6,
	// pit 7 is empty so pit 8 (3 seeds) is captured.
	if g.score[0] != 3 {
		t.Fatalf("expected score 3, got %d", g.score[0])
	}
	if g.board[1] != 1 {
		t.Fatalf("expected pit 1 to hold 1 seed, got %d", g.board[1])
	}
	for i := 3; i <= 6; i++ {
		if g.board[i] != 1 {
			t.Fatalf("expected pit %d to hold 1 seed, got %d", i, g.board[i])
		}
	}
	if g.board[0] != 0 || g.board[2] != 0 || g.board[8] != 0 {
		t.Fatal("source, relay and captured pits should be empty")
	}
	if g.turn != 1 || g.status != statusActive {
		t.Fatal("turn should pass to Player 2 and game should continue")
	}
}

func TestGameEndsWhenMoverHasNoSeeds(t *testing.T) {
	g := &Game{status: statusActive, turn: 0}
	g.board[7] = 4

	finishIfDone(g)

	if g.status != statusFinished {
		t.Fatal("game should be finished")
	}
	if g.score[1] != 4 || winner(g) != 1 {
		t.Fatalf("Player 2 should win with 4, got %d", g.score[1])
	}
}

func TestEmptyPitPanics(t *testing.T) {
	g := &Game{status: statusActive}
	g.board[1] = 1
	defer func() {
		if recover() == nil {
			t.Fatal("expected panic when playing an empty pit")
		}
	}()
	applyMove(g, 0)
}

func TestFullFlow(cur realm, t *testing.T) {
	alice := testutils.TestAddress("alice")
	bob := testutils.TestAddress("bob")

	testing.SetRealm(testing.NewUserRealm(alice))
	id := NewGame(cross(cur))

	testing.SetRealm(testing.NewUserRealm(bob))
	JoinGame(cross(cur), id)

	testing.SetRealm(testing.NewUserRealm(alice))
	Play(cross(cur), id, 1)

	g := games[id]
	total := g.score[0] + g.score[1]
	for i := 0; i < totalPits; i++ {
		total += g.board[i]
	}
	if total != totalPits*seedsPerPit {
		t.Fatalf("seeds must be conserved, got %d", total)
	}
	if g.turn != 1 {
		t.Fatal("turn should pass to Player 2")
	}
	if !strings.Contains(Render(strconv.Itoa(id)), "Player 1") {
		t.Fatal("render should show the board")
	}
}
