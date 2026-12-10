#!/usr/bin/sed -f
#
# Seditaire - Klondike Solitaire in `sed`
# =======================================
#
# [Seditaire](/) is a POSIX-compliant terminal interface for playing
# [Klondike Solitaire](https://en.wikipedia.org/wiki/Klondike_(solitaire))
# written entirely in `sed`.
#
# <p align="center"><img src="/demo.png" alt="demo of Seditaire" width="400" /></p>
#
# How to play
# -----------
#
# ### Running the game
#
# Running Seditaire can be as simple as
# ```sh
# sed -f seditaire.sed
# ```
# in a terminal window of size at least 32×18. As with most `sed` games, you
# need to enter a first input before the game can start. This first input will
# be the seed for shuffling the deck; the seed works best when consisting of
# alphanumeric characters (a-z, A-Z, and 0-9).
#
# A recommended alternative is to use the `date` builtin as follows:
# ```sh
# sed -e `date +1s/$/%s/` -f seditaire.sed
# ```
#
# Other options include using `awk`'s `srand()` and `rand()` functions:
# ```sh
# sed -e `awk 'BEGIN{srand();printf"1s/$/%i/",rand()*100000000}'` -f seditaire.sed
# ```
# or `bash`'s `$RANDOM` function:
# ```sh
# sed -e 1s/$/$RANDOM/ -f seditaire.sed
# ```
# (but this last option is not POSIX-compliant).
#
# ### Gameplay
#
# Seditaire plays the variant of Klondike Solitaire where you turn cards three
# at a time from the stock to the wastepile, you may pass through the stock as
# many times as you want, and you may move cards from the foundations to the
# columns.
#
# [After the first input](#running-the-game), you may enter
# - `quit` to quit the game;
# - `new` to start a new game;
# - `help` to point you to this file;
#
# or a move option:
# - `'` (single quote) to turn three cards from the stock to the wastepile;
# - `<source><target>` to move a card or cards from the `<source>` pile to the
#   `<target>` pile, where `<source>` and `<target>` are *keys*. The key of
#   each pile is displayed on the board:
#   - `q` for the wastepile (this key may be omitted);
#   - `awsedrf` for the seven columns;
#   - `zxcv` for the foundations, or `g` to automatically find the right
#     foundation.
#
# ### Remapping keys
#
# The key layout is designed for a QWERTY keyboard. If you want to remap the
# keys, modify the following line in [Move commands](#move-commands)
# ```sed
# y/'qawsedrfgzxcv/t01234567f89!@/
# ```
# by substituting the string `'qawsedrfgzxcv` with your own keys. To change the
# keys displayed on the board, modify the appropriate lines in
# [Final touches](#step-5-final-touches).
#
# ### Dark mode
#
# For a "dark mode" or no color at all, uncomment the appropriate block in
# [Changing appearance](#changing-appearance).
#
# License and acknowledgements
# ----------------------------
#
# This software is distributed under the following pseudo-license/senryū:
#
##     Change and share freely,
##     our liabilities waived——
##      this notice shall stay.
#
# This software was partly inspired by
# [sedtris](https://github.com/uuner/sedtris) by Julia Jomantaite, the games on
# [sed.sf.net](https://sed.sourceforge.io/#gamez), and the
# [cellular automaton implementation](https://github.com/Circiter/elementary-ca-in-sed)
# by Circiter. The license is inspired by the
# [LIMERICK Poetic License](https://github.com/alexgenaud/Poetic-License) by
# Alexander Genaud.
#
# Line-by-line documentation
# --------------------------
#
# We now go through the code, line by line.
#
# As mentioned above ([Running the game](#running-the-game)), the first input
# is treated differently. The rest of the inputs jump to the
# [`:play`](#player-command-parsing) label.
#
1 !b play
#
# ### Pseudo-RNG
#
# To pseudo-randomly shuffle the deck, we use Wolfram's elementary cellular
# automaton [Rule 30](https://en.wikipedia.org/wiki/Rule_30). The
# implementation (in `:setup`) is inspired by that of
# [Circiter](https://github.com/Circiter/elementary-ca-in-sed); in particular
# the cells wrap around. The seed to the automaton is calculated from the
# player's first input (see [Running the game](#running-the-game)) by roughly
# translating it into a *binary seed*, as implemented below.
#
# Using the cellular automaton's last bit as a pseudo-random binary generator,
# we shuffle the deck using reverse riffle shuffling: specifically, we use the
# bits to randomly split the deck in two, and then recombine the two halves. We
# shuffle 8 times, which is roughly the recommended amount of shuffling[^1].
# The string that we maintain in the pattern space is of the form (without the
# newlines)
# 
# >     <automaton rules>
# >     ~<cells>      # initially the binary seed
# >     ~<deck>~      # consisting of characters a-z and A-Z
# >     ~<1st half>   # initially empty
# >     ~<2nd half>   # initially empty
# >     ~<tally>      # decremented after every successful shuffle
#
# See [Game state encoding](#game-state-encoding) for details about how the
# deck of cards is encoded.
#
1 {
  # Set seed from alphanumeric input, or fix seed if empty input
  s/^$/314159/
  # Translate alphabet to numbers
  y/abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ/0123456789012345678901234567890123456789012345678901/
  s/[^0-9]//g
  s/0/000/g
  s/1/001/g
  s/2/010/g
  s/3/011/g
  s/4/100/g
  s/5/101/g
  s/6/110/g
  s/7/111/g
  s/8/010/g
  s/9/101/g
}

:setup
  # Copy binary seed to hold space
  h
  # Rule 30
  s/.*/000=0001=1010=1011=1100=1101=0110=0111=0~&/
  # Card deck & tally marks
  s/$/~abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ~~~--------/

  :loops
    # Wrap-around boundary & pointer
    s/~\([01]\)\([01]*\)\([01]\)~/~>\3\1\2\3\1~/

    # Step cellular automaton
    :loopca
      s/\(.\)\(..\)=\(.\)\(.*\)>\1\2/\1\2=\3\4\3>\2/
    t loopca

    # Sort card according to last bit
    s/0>..~\([^~]\)\([^~]*~\)/0~\2\1/
    s/1>..~\([^~]\)\([^~]*~[^~]*~\)/1~\2\1/
  t loops
    # Recombine both halves of the deck and decrement tally
    s/>..~~\([^~]*\)~\([^~]*\)~\(-*\)-$/~\1\2~~~\3/
  t loops
#
# ### Game state encoding
#
# The game state is stored in a string as follows (without the newlines):
#
# >     <message>               # game message (if any)
# >     ~h1<card list>          # hidden part of column 1
# >     ~v1<reverse card list>  # visible part of column 1
# >     ...
# >     ~h7<card list>          # hidden part of column 7
# >     ~v7<reverse card list>  # visible part of column 7
# >     ~h0<card list>          # stock
# >     ~v0<reverse card list>  # wastepile
# >     ~v8<reverse card list>  # foundation for hearts
# >     ~v9<reverse card list>  # foundation for spades
# >     ~v!<reverse card list>  # foundation for diamonds
# >     ~v@<reverse card list>  # foundation for clubs
# >     ~s0<binary seed>        # seed for initial shuffle
# >     ~m0<matching pattern>   # used when validating moves
# >     ~<truncated input>      # used to report back to the player
#
# `h` corresponds to a hidden pile of cards; `v` to a visible one. The indexing
# of the piles goes from left to right on the board (with `9` < `!` < `@`); the
# order of the piles in the string is optimized for move processing. Cards are
# encoded by the letters `a-z` and `A-Z`, in lexicographic order by  suit then
# value. The suits are ordered: heart, spade, diamond, club. For example, `s`
# corresponds to the 6 of spades. See [Move commands](#move-commands) for
# details about the matching pattern and the suit order.
#
  # Keep only shuffled deck and seed
  G
  s/^.*~~\([^~]*\)~\([^~]*\)~.*\n\(.*\)$/\1\2~\3/

  # Deal out columns, split into hidden and visible parts
  s/^\(.\)\(..\)\(...\)\(....\)\(.....\)\(......\)\(.......\)/\11\22\33\44\55\66\77/
  s/\([^0-9~]*\)\([^0-9~]\)\([0-9]\)/h\3\1~v\3\2~/g

  # Initialize the rest of the game state
  s/\(.*\)~\([^~]*\)~\([^~]*\)$/~\1~h0\2~v0~v8~v9~v!~v@~s0\3~m0abcdefghijklm nopqrstuvwxyz ABCDEFGHIJKLM NOPQRSTUVWXYZ abcdefghijklm nopqrstuvwxyz ABCDEFGHIJKLM~/
  b display
#
# ### Player command parsing
#
# We now parse player inputs, which are either moves or not.
#
:play
  # Clear previous game state message
  x
  s/^[^~]*~/~/
  x

  # DEBUG: log input
  # w seditaire.log
#
# #### Non-move commands
#
# They are `quit`, `new`, `help`, and the empty command. In particular, `new`
# increments the binary seed in order to generate a new game.
#
  /^quit$/{
    # clear pattern space and move cursor up
    s/.*/[1A/
    q
  }

  /^$/ {
    g
    b display
  }

  /^new$/ {
    s/.*//
    x
    # Isolate and increment game seed
    s/^.*s0\([01]*\)~.*$/0\1/
    s/0\(1*\)$/2\1/
    :loopb
      s/1\(1*\)$/0\1/
    t loopb
    s/2/1/
    s/$.//
    b setup
  }

  /^help$/ {
    s/.*/[33mSee code, or type "quit" to exit[0m/
    G
    s/\n//
    b display
  }
#
# #### Move commands
#
# In this version of Klondike,
# - cards are turned three at a time from the stock to the wastepile;
# - the player may pass through the deck as many times as they want;
# - cards may be moved from the foundations to the columns.
#
# Before processing moves, we save the first two characters of input (removing
# `~`s) to the hold space in case we need to report it back to the player. The
# reason we truncate the input is that our message should be 18 characters or
# fewer in order to avoid the risk of covering cards when displayed.
#
  s/~//g
  s/^\(..\)..*/\1…/
  H
#
# Here is where you may remap player inputs:
#
  y/'qawsedrfgzxcv/t01234567f89!@/
#
# We now process moves. In order to determine if a card can be stacked on top
# of another card (i.e. when moving a card to a foundation, or moving a card
# onto a column), we use the following string, called the *matching pattern*:
#
# > `abcdefghijklm nopqrstuvwxyz ABCDEFGHIJKLM NOPQRSTUVWXYZ abcdefghijklm nopqrstuvwxyz ABCDEFGHIJKLM`
#
# A card can be put on top of another in a foundation if the former directly
# precedes the latter. A card can be put on top of another in a column if the
# former is 13 + 28*n* characters after the latter. It is for this reason that
# the suits are ordered to alternate red and black.
#
  # Turn
  /^t$/ {
    g
    # Reset stock
    /h0~/ {
      s/h0~v0\([^~]*\)~/h0\1~v0~/
      b display
    }
    # Turn up to 3 cards
    // !{
      s/\([a-zA-Z]\)~v0/~v0\1/
      s//~v0\1/
      s//~v0\1/
      b display
    }
  }

  # Insert wastepile key if omitted
  s/^.$/0&/
  
  # Wastepile/column to foundation
  /^[0-7][f89!@]$/ {
    G
    # Detect foundation suit
    s/^\(.\)f\n\(.*v\1[a-m]\)/\18\2/
    s/^\(.\)f\n\(.*v\1[n-z]\)/\19\2/
    s/^\(.\)f\n\(.*v\1[A-M]\)/\1!\2/
    s/^\(.\)f\n\(.*v\1[N-Z]\)/\1@\2/
    # If foundation not empty: use matching pattern
    /^\(.\)\(.\)\(.*v\1\)\([^~]\)\(.*v\2\)\([^~]\)\(.*m0.*\6\4.*~\)/ {
      s//\3\5\4\6\7/
      b colcheck
    }
    # If foundation empty: source card must be an Ace
    /^\(.\)\(.\)\(.*v\1\)\([anAN]\)\(.*v\2\)~/ {
      s//\3\5\4~/
      b colcheck
    }
    b fallback
  }

  # Wastepile/foundation to column
  /^[089!@][1-7]$/ {
    G
    # If column not empty: use matching pattern
    /^\(.\)\(.\)\n\(.*v\2\)\([^~]\)\(.*v\1\)\([^~]\)\(.*m0.*\4.\{12\}\(.\{28\}\)*\6.*~\)/ {
      s//\3\6\4\5\7/
      b display
    }
    # If column empty: source card must be a King
    /^\(.\)\(.\)\n\(.*v\2\)\(~.*v\1\)\([mzMZ]\)/ {
      s//\3\5\4/
      b display
    }
    b fallback
  }

  # Column to column
  /^[1-7]\{2\}$/ {
    G
    # Move left to right, normal case: use matching pattern
    /^\(.\)\(.\)\n\(.*v\1\)\([^~]*\)\([^~]\)\(.*v\2\)\([^~]\)\(.*m0.*\7.\{12\}\(.\{28\}\)*\5.*~\)/ {
      s//\3\6\4\5\7\8/
      b colcheck
    }
    # Move right to left, normal case: use matching pattern
    /^\(.\)\(.\)\n\(.*v\2\)\([^~]\)\(.*v\1\)\([^~]*\)\([^~]\)\(.*m0.*\4.\{12\}\(.\{28\}\)*\7.*~\)/ {
      s//\3\6\7\4\5\8/
      b colcheck
    }
    # Move left to right, empty target: source card must be a King
    /^\(.\)\(.\)\n\(.*v\1\)\([^~]*[mzMZ]\)\(.*v\2\)~/ {
      s//\3\5\4~/
      b colcheck
    }
    # Move right to left, empty target: source card must be a King
    /^\(.\)\(.\)\n\(.*v\2\)\(~.*v\1\)\([^~]*[mzMZ]\)/ {
      s//\3\5\4/
      b colcheck
    }
    b fallback
  }
#
# #### Miscellaneous code blocks
#
# Fallback case: either a move failed or it was never successfully parsed.
# Restore game state from hold space and add message
#
:fallback
  g
  s/^\(.*\)\n\(.*\)$/[33mInvalid move: \2[0m\1/
  b display
#
# Column check: find columns with no visible card on top, and flip their top
# card.
#
:colcheck
  s/\([a-zA-Z]\)\(~v[1-7]\)~/\2\1~/
  b display
#
# ### Game display
#
# The display looks something like this:
#
# >     ##  ** -- == ≡≡ ≡≡ ≡≡ ≡≡  .♥
# >     **     ** ** ** -- == ≡≡  .♠
# >     **              ** ** **  .♦
# >     **                        .♣
# >     
# >     ...
# >     <message>
# >     <player input>
#
# The stock is on the left, with the top three cards of the wastepile visible.
# The foundations are on the right, with a specific suit order. The columns are
# in the center, with the hidden cards represented somewhat compactly by `-`,
# `=`, and `≡` characters, indicating 1, 2, and 3 hidden cards, respectively.
#
# The display is colored using ANSI escape codes. We also use escape codes to
# move the cursor up, in order to update the display in place. The display, not
# including the input line, is 32 characters wide and 16 characters tall. There
# are two extra lines at the bottom for the input and the line created when the
# player hits `<enter>`.
#
:display
  # Win condition: replace message
  /v8m.*v9z.*v!M.*v@Z/ {
    s/^[^~]*~/[107;91mWin![0m~/
  }
  # Remove saved input
  s/\n.*//
  # DEBUG: log game state
  # w seditaire.log
  # Copy game state to hold space
  h
#
# #### Step 1: transform game state in pattern space
#
# For each pile of cards, we determine the sprites that will be added to the
# display. These sprites are encoded by single character *sprite codes*, which
# will later be replaced by the actual sprites.
#
  # Strip message, seed, and matching pattern
  s/^[^~]*~\(.*\)s0.*$/\1/
  # Foundations: empty foundations are given their own codes `89!@`.
  s/\(v[89!@][^~]\)[^~]*/\1/g
  s/v\([89!@]\)~/v\1\1~/g
  # Columns: empty columns are marked
  s/\(h[1-7]~v[1-7]\)~/\10~/g
  # Hidden columns: group by threes
  s/\(h[1-7][^~]*\)[^~]\{3\}/\13/g
  s/\(h[1-7][^~3]*\)[^~3]\{3\}/\13/g
  s/\(h[1-7][^~3]*\)[^~3]\{2\}/\12/g
  s/\(h[1-7][^~32]*\)[^~32]/\11/g
  # Merge columns in reverse
  s/h\([1-7]\)\([^~]*\)~v.\([^~]*\)/\3\2\1c/g
  # Stock
  s/h0~/h00~/
  s/h0[a-zA-Z]~/h01~/
  s/h0[a-zA-Z]\{2\}~/h02~/
  s/h0[a-zA-Z]\{3\}~/h03~/
  s/h0[a-zA-Z]\{4\}[^~]*~/h04~/
#
# #### Step 2: Add display on top of pattern space
#
  # Last row
  s/^/                  5c 6c 7c      ~/
  # Rest of rows
  s/^/                                ~  h0  1c 2c 3c 4c 5c 6c 7c  v8  ~  wp  1c 2c 3c 4c 5c 6c 7c  v9  ~  wp  1c 2c 3c 4c 5c 6c 7c  v!  ~  wp  1c 2c 3c 4c 5c 6c 7c  v@  ~==========/
  s/=/      1c 2c 3c 4c 5c 6c 7c      ~/g
#
# #### Step 3: Fill in display with sprite codes
#
  # Stock
  s/h0\(.*\)h0\(.\)~/\2\1/
  # Wastepile: take first three in reverse order
  s/wp\(.*v0[^~]\{2\}\)\([^~]\)/\2\1/
  s/wp\(.*v0[^~]\)\([^~]\)/\2\1/
  s/wp\(.*v0\)\([^~]\)/\2\1/
  s/wp/  /g
  s/v0[^~]*~//
  # Foundations all in one go
  s/v8\(.*\)v9\(.*\)v!\(.*\)v@\(.*\)v8\(.\)~v9\(.\)~v!\(.\)~v@\(.\)~/\5\1\6\2\7\3\8\4/
  # Columns
  :loopc
    s/\([1-7]c\)\(.*\)\([^~ ]\)\(\1~\)/\3\2\4/
  t loopc
  s/[1-7]c /   /g
  s/[1-7]c~//g
#
# #### Step 4: Render sprites
#
# Sprites are colored using [ANSI escape codes](https://en.wikipedia.org/wiki/ANSI_escape_code#Colors).
# For them to work in `sed`, the escape character `\033` has to be written
# literally as ``, which may look like a blank space, depending on the code
# viewer.
#
# **Side note:** I chose to represent the 10 cards by Cyrillic character `Ю`. If
# this does not render well, or just bothers you, you can consider the Roman
# alternative `X`.
#
  # Translate digit sprite codes (stacks & empty foundations)
  y/0123489!@/.-=≡#♥♠♦♣/

  # Cards
  s/\([a-m]\)/\1♥/g
  s/\([n-z]\)/\1♠/g
  s/\([A-M]\)/\1♦/g
  s/\([N-Z]\)/\1♣/g
  y/abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ/A23456789ЮJQKA23456789ЮJQKA23456789ЮJQKA23456789ЮJQK/
  s/\([^ ][♥♦]\)/[107;91m\1[42;97m/g
  s/\([^ ][♠♣]\)/[107;30m\1[42;97m/g

  # Stacks
  s/\./../g
  # Write things out like this because I get an illegal byte sequence otherwise
  s/-/[44;97m--[42;97m/g
  s/=/[44;97m==[42;97m/g
  s/≡/[44;97m≡≡[42;97m/g
  s/#/[44;97m##[42;97m/g

  # Empty foundations
  s/ \([♥♠♦♣]\)/ .\1/g
#
# #### Step 5: Final touches
#
  # Display command keys
  s/^[^~]*/   q   a  w  s  e  d  r  f   g  /
  s/~./~'/
  s/.~/z~/2
  s/.~/x~/3
  s/.~/c~/4
  s/.~/v~/5

  # Add green on every line
  s/^/[42;97m/
  s/~$/[0m/
  s/~/[0m~[42;97m/g

  # Add message: copy game state from hold space and extract first line
  G
  s/\n\([^~]*\)~.*$/~~[2A\1/

  # Restore newlines
  s/~/\
/g

  # Move cursor up: 1 line for the first input, more for following inputs.
  # Clear some lines do avoid lag-induced artifacts
  1 s/^/[1A/
  1 !s/^/[2K[1A[2K[16A[2K/
#
# #### Changing appearance
# 
# For a more native appearance, uncomment the following block:
#
  # s/\[42;97m/[90m/g
  # s/\[44;97m//g
  # s/\[107;30m\([^ ]*\)/[0m\1[90m/g
  # s/\[107;91m\([^ ]*\)/[91m\1[90m/g
#
# For no color at all, uncomment the following line:
#
  # s/\[\([0-9]*;\)*[0-9]*m//g
#
# Once the end of the file is reached, the display string is copied to the
# terminal.
#
# About this repository
# ---------------------
#
# This repository was written by Isaac Ren in July 2026.
#
# The [README](/README.md) and [license](/LICENSE) were generated from the
# source file [`seditaire.sed`](/seditaire.sed) by the following shell script:
# ```sh
# sed '1d;s/^##* /#/;H;/^#/!d;s/.*//;x;s/..*\n/```sed&```\
# \
# /;s/\n#//' seditaire.sed > README.md
# sed -n 's/^##     //w LICENSE' seditaire.sed
# ```
#
# [^1]: See this
#     [Wikipedia article](https://en.wikipedia.org/wiki/Gilbert%E2%80%93Shannon%E2%80%93Reeds_model)
#     for a general reference about the model for riffle shuffling and some
#     heuristics for doing 7 shuffles. I chose to do 8 because our source of
#     RNG is not so good, and I'm also not sure why a TV distance of ~1/3 is
#     considered good enough.  
#     Regarding the randomness of Rule 30 on a cellular automaton whose cells
#     wrap around, I was not able to find a good reference. The effect of the
#     implementation seems good (read: random) enough, and the number of
#     Solitaire games that one plays in a lifetime is surely insignificant
#     compared to 52!. Therefore, an algorithm that is not likely to repeat
#     itself should be good enough, even if it is not uniformly random.