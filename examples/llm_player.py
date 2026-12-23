"""Gives a seat of the game to Gemini:

    pip install google-genai pygame
    export GEMINI_API_KEY=...
    rlc-pygame src/game_ui.rl -i src --player 0=examples/llm_player.py:choose

rlc-pygame calls choose with the state each time the seat has to decide, and
plays the action it returns. Another model only needs another ask.
"""
import functools
import glob
import os
import random
import re

MODEL = os.environ.get("LLM_MODEL", "gemini-2.0-flash")
SRC = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "src")


@functools.cache
def rules():
    texts = []
    for path in sorted(glob.glob(os.path.join(SRC, "**", "*.rl"), recursive=True)):
        if not path.endswith(("game_ui.rl", "game_orders.rl")):
            with open(path) as file:
                texts.append(file.read())
    return "\n".join(texts)


@functools.cache
def client():
    from google import genai

    return genai.Client()


def ask(prompt):
    return client().models.generate_content(model=MODEL, contents=prompt).text or ""


def choose(state):
    actions = state.legal_actions
    if len(actions) == 1:
        return actions[0]
    choices = "\n".join(f"{i}: {action}" for i, action in enumerate(actions))
    answer = ask(
        f"These are the rules of a game:\n{rules()}\n\n"
        f"This is its state:\n{state.state}\n\n"
        f"You are the player with owned_by_player1 {bool(state.state.board.current_decision_maker)}. "
        f"These are your legal actions:\n{choices}\n\n"
        "Explain your choice in one sentence, then write the number of the action alone on the last line."
    )
    print(answer, flush=True)
    numbers = re.findall(r"\d+", answer)
    if numbers and int(numbers[-1]) < len(actions):
        return actions[int(numbers[-1])]
    print("no legal action in the answer, playing at random", flush=True)
    return random.choice(actions)
