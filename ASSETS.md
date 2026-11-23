# Third-party assets

## Chess board and pieces

The chess board and piece images are vendored from
[lichess-org/lila](https://github.com/lichess-org/lila) at commit
`ffa4be8221645f143b05948dd591545f2b004225`.

| Files | Source | Author(s) | License |
| --- | --- | --- | --- |
| `priv/static/images/boards/blue.png` | `public/images/board/blue.png` | the lila authors and [pirouetti](https://lichess.org/@/pirouetti) | [AGPLv3+](https://github.com/lichess-org/lila/blob/master/LICENSE) |
| `priv/static/images/pieces/gioco/*.svg` | `public/piece/gioco/*.svg` | [sadsnake1](https://lichess.org/@/sadsnake1) | [CC BY-NC-SA 4.0](https://creativecommons.org/licenses/by-nc-sa/4.0/) |

## Golden Board anthology

`priv/anthology/golden_board.pgn` is a verbatim copy of
`inputs/anthology.pgn` from
[arlegotin/golden-board](https://github.com/arlegotin/golden-board) at commit
`3b422f02ca5968d481f688b9e9dd4ee3b9b1abbe`, curated by
[Artem Legotin](https://artemlegotin.com/golden-board/). The file holds the 64
games and their seven tag roster; it has no annotations. The upstream
repository does not declare a license for the file. The chess moves
themselves are records of played games and are not copyrightable; the
selection is credited here and on the `/golden` page.

The file is read by `ChessUI.GoldenBoard`; it is a PGN document, not a board
or piece asset.

The source code of this project is MIT licensed. The vendored assets keep
their original licenses; in particular the Gioco piece set is licensed for
non-commercial use.

The board and piece assets are looked up through `ChessUIWeb.ChessAssets`, so
another board theme or piece set can be added later without changing the board
component.
