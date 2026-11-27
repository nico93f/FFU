# The song factory

Songs made by playing the game's own instruments. The plan, the user's words and how it runs are in `docs/song-factory.md`.

It grows its own knowledge, a folder per category: `categories/<category>/`, where a category is anything a song can be asked to be like (a genre, a mood, a band's style, one song). In each:

- `knowledge.md`: how to make songs in this category with this game (research in our own words, what worked, what the user liked), how mature it is at the top;
- `feedback.md`: the user's reactions, word for word and dated;
- `walls.md`: what the game lacked or made awkward, for the game's lead;
- `songs/<song>/`: each song tried, with its plan, presses, notes, the game song file `song.json` and `about.json` (`{"title", "category", "verdict": "waiting" | "kept" | "thrown", "made"}`). Kept ones are the category's library. The game's list of songs reads these folders: a song can be loaded in the game the moment it is made.

An agent reads the folder before making a song, adds what it learns (unless the category is mature: about ten kept songs), and leaves the next agent an easier time. Songs are heard on the listening page (`auditions/<date>-factory-.../`). A kept song joins the game's list of songs.

The factory never changes the game's code: what it lacks goes into `walls.md`.
