#!/usr/bin/sed -f
#
# Seditaire - Klondike Solitaire in `sed`
# =======================================
#
# Seditaire is, or aims to be, a POSIX-compliant terminal interface for playing
# [Klondike Solitaire](https://en.wikipedia.org/wiki/Klondike_(solitaire)).
#
# <p align="center"><img src="demo.png" alt="demo of Seditaire" width="400" /></p>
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
# be the seed for shuffling the deck; an empty seed will always give the same
# game. The seed works best when consisting of alphanumeric characters (a-z,
# A-Z, and 0-9).
#
# A recommended alternative is to use the `date` builtin to generate your seed
# as follows:
# ```sh
# sed -e `date +1s/^$/%s/` -f seditaire.sed
# ```
#
# Other options include using `awk`'s `srand()` and `rand()` functions:
# ```sh
# sed -e `awk 'BEGIN{srand();printf"s/^$/%i/",rand()*100000000}'` -f seditaire.sed
# ```
# or `bash`'s `$RANDOM` function:
# ```sh
# sed -e s/^$/$RANDOM/ -f seditaire.sed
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
# [After the first input](#running-the-game), you may enter a non-move option
# - `quit`: quit the game;
# - `new`: start a new game;
# - `help`: points you to this file;
#
# or a move option
# - `'` (single quote): to turn three cards from the stock to the wastepile;
# - `<source><target>`: move a card or cards from the `<source>` pile to the
#   `<target>` pile, where `<source>` and `<target>` are *keys*. The key of
#   each pile is displayed on the board:
#   - `q` for the wastepile. This key may be omitted.
#   - `awsedrf` for the seven columns.
#   - `zxcv` for the foundations. You may also use `g` when moving a card to
#     a foundation pile to automatically detect its suit.
#
# and then hit `<enter>`.
#
# ### Remapping keys
#
# The key layout is designed for a QWERTY keyboard. You might have a better
# layout for your setup, thus requiring remapping the keys. The easiest way to
# remap keys is to translate your inputs using a `y` command. Insert a line at
# the beginning of the parsing of move commands (see
# [Move commands](#move-commands)) of the form
# ```sed
# y/xxxxxxxxxxxxxx/'qawsedefgzxcv/
# ```
# where you replace the `x`s with your keys. In order to change the appearance
# of the board accordingly, modify the appropriate lines in
# [Final touches](#step-5-final-touches).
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
# is treated differently. The rest of the inputs jump to the `:play` label
# ([Player command parsing](#player-command-parsing)).
#
1 !b play
1 {
#
# ### Pseudo-RNG
#
# To obtain a pseudo-randomly shuffled deck, we use Wolfram's elementary
# cellular automaton [Rule 30](https://en.wikipedia.org/wiki/Rule_30). The
# implementation (in `:setup`) is inspired by that of
# [Circiter on GitHub](https://github.com/Circiter/elementary-ca-in-sed);
# in particular we are using a version where the cells wrap around. The seed to
# the automaton is the player's first input; a suggested seed is the `date +%s`
# command (see [Running the game](#running-the-game)). The seed is then roughly
# translated into a *binary seed*, as implemented below.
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
      s/\([^~]\)\([^~][^~]\)=\([^~]\)\([^~]*~[^~]*\)>\1\2/\1\2=\3\4\3>\2/
    t loopca

    # Sort card according to last bit
    s/0>..~\([a-zA-Z]\)\([^~]*~\)/0~\2\1/
    s/1>..~\([a-zA-Z]\)\([^~]*~[^~]*~\)/1~\2\1/
  t loops
    # recombine both halves of the deck
    s/>..~~\([^~]*\)~\([^~]*\)~\([^~]*\)-$/~\1\2~~~\3/
  t loops
#
# ### Game state encoding
#
# The game state is stored in a string as follows (without the newlines):
#
# >     <message>               # game message (if any)
# >     ~f6<reverse card list>  # foundation for hearts
# >     ~f7<reverse card list>  # foundation for spades
# >     ~f8<reverse card list>  # foundation for diamonds
# >     ~f9<reverse card list>  # foundation for clubs
# >     ~h0<card list>          # hidden part of column 0
# >     ~v0<card list>          # visible part of column 0
# >     ...
# >     ~h6<card list>          # hidden part of column 6
# >     ~v6<card list>          # visible part of column 6
# >     ~s0<card list>          # stock
# >     ~w0<reverse card list>  # wastepile
# >     ~s1<binary seed>        # seed for initial shuffle
# >     ~m0<matching pattern>   # used when validating moves
# >     ~<truncated input>      # used to report back to the player
#
# Cards are encoded by the letters `a-z` and `A-Z`, in lexicographic order by
# suit then value. The suits are ordered: heart, spade, diamond, club. For
# example, `s` corresponds to the 6 of spades. See
# [Move commands](#move-commands) for details about the matching pattern and
# the suit order.
#
  # Keep only shuffled deck and seed
  G
  s/^.*~~\([^~]*\)~\([^~]*\)~.*\n\(.*\)$/\1\2~\3/

  # Deal out columns, split into hidden and visible parts
  s/^\(.\)\(..\)\(...\)\(....\)\(.....\)\(......\)\(.......\)/\10\21\32\43\54\65\76/
  s/\([^0-9~]*\)\([^0-9~]\)\([0-9]\)/h\3\1~v\3\2~/g

  # Initialize the rest of the game state
  s/\(.*\)~\([^~]*\)~\([^~]*\)$/~f6~f7~f8~f9~\1~s0\2~w0~s1\3~m0abcdefghijklm nopqrstuvwxyz ABCDEFGHIJKLM NOPQRSTUVWXYZ abcdefghijklm nopqrstuvwxyz ABCDEFGHIJKLM~/
  b display
#
# ### Player command parsing
#
# The player inputs commands. These commands are either moves or not. Non-moves
# are handled first: this includes quitting the game, starting a new game,
# getting help, and doing nothing.
#
# In this version of Klondike,
# - cards are turned three at a time from the stock to the wastepile;
# - the player may pass through the deck as many times as they want;
# - cards may be moved from the foundations to the columns.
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
    s/^.*s1\([01]*\)~.*$/0\1/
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
# Optionally remap keys here:
#
  # y/xxxxxxxxxxxxxx/'qawsedefgzxcv/
#
# Before processing moves, we save the first two characters of input (removing
# `~`s) to the hold space in case we need to report it back to the player. The
# reason we truncate the input is that our message should be 18 characters or
# fewer in order to avoid the risk of covering cards when displayed.
#
  s/~//g
  s/^\(..\)\(..*\)$/\1…/
  H
#
# We now process moves. In order to figure out if a card can be stacked on top
# of another card (e.g. when moving a card to a foundation, or moving a card
# onto a column), we use the following string, called the *matching pattern*:
#
# > `abcdefghijklm nopqrstuvwxyz ABCDEFGHIJKLM NOPQRSTUVWXYZ abcdefghijklm nopqrstuvwxyz ABCDEFGHIJKLM`
#
# A card can be put on top of another in a foundation if the former directly
# precedes the latter. A card can be put on top of another in a column if the
# former is 13 or 41 characters after the latter. It is for this reason that
# the order of suits alternates red and black suits.
#
  # Turn
  /^'$/ { g
    # Reset stock
    /s0~/ {
      s/s0~w0\([a-zA-Z]*\)~/s0\1~w0~/
      b display
    }
    # Turn up to 3 cards
    /s0~/ !{
      s/\([a-zA-Z]\)~w0/~w0\1/
      s/\([a-zA-Z]\)~w0/~w0\1/
      s/\([a-zA-Z]\)~w0/~w0\1/
      b display
    }
  }

  # Omit wastepile key
  s/^q\(.\)$/\1/
  
  # Wastepile to foundation
  /^[gzxvc]$/ {
    # Translate player codes and find which foundation
    y/zxcv/6789/
    G
    s/\n//g
    s/^g\(.*w0\)\([a-m]\)/6\1\2/
    s/^g\(.*w0\)\([n-z]\)/7\1\2/
    s/^g\(.*w0\)\([A-M]\)/8\1\2/
    s/^g\(.*w0\)\([N-Z]\)/9\1\2/
    # If foundation not empty: use matching pattern
    /^\([6-9]\)\(.*f\1\)\([^~]\)\(.*w0\)\([^~]\)\(.*m0.*\3\5.*~\)/ {
      s//\2\5\3\4\6/
      b display
    }
    # If foundation empty: source card must be an Ace
    /^\([6-9]\)\(.*f\1\)\(~.*w0\)\([anAN]\)/ {
      s//\2\4\3/
      b display
    }
    b fallback
  }

  # Column to foundation
  /^[awsedrf][gzxvc]$/ {
    # Translate player keys and find which foundation
    y/awsedrfzxcv/01234566789/
    G
    s/\n//g
    s/^\([0-6]\)g\(.*v\1[^~]*\)\([a-m]\)~/\16\2\3~/
    s/^\([0-6]\)g\(.*v\1[^~]*\)\([n-z]\)~/\17\2\3~/
    s/^\([0-6]\)g\(.*v\1[^~]*\)\([A-M]\)~/\18\2\3~/
    s/^\([0-6]\)g\(.*v\1[^~]*\)\([N-Z]\)~/\19\2\3~/
    # If foundation not empty: use matching pattern
    /^\([0-6]\)\([6-9]\)\(.*f\2\)\([^~]\)\(.*v\1[^~]*\)\([^~]\)\(.*m0.*\4\6.*~\)/ {
      s//\3\6\4\5\7/
      b colcheck
    }
    # If foundation empty: source card must be an Ace
    /^\([0-6]\)\([6-9]\)\(.*f\2\)\(~.*v\1[^~]*\)\([anAN]\)/ {
      s//\3\5\4/
      b colcheck
    }
    b fallback
  }

  # Wastepile to column
  /^[awsedrf]$/ {
    y/awsedrf/0123456/
    G
    s/\n//g
    # If column not empty: use matching pattern
    /^\([0-6]\)\(.*v\1[^~]*\)\([^~]\)\(.*w0\)\([^~]\)\(.*m0.*\3.\{12\}\(.\{28\}\)*\5.*~\)/ {
      s//\2\3\5\4\6/
      b display
    }
    # If column empty: source card must be a King
    /^\([0-6]\)\(.*v\1\)\(~.*w0\)\([mzMZ]\)/ {
      s//\2\4\3/
      b display
    }
    b fallback
  }

  # Foundation to column
  /^[zxcv][awsedrf]$/ {
    y/awsedrfzxcv/01234566789/
    G
    s/\n//g
    # If column not empty: use matching pattern
    /^\([6-9]\)\([0-6]\)\(.*f\1\)\([^~]\)\(.*v\2[^~]*\)\([^~]\)\(.*m0.*\6.\{12\}\(.\{28\}\)*\4.*~\)/ {
      s//\3\5\6\4\7/
      b display
    }
    # If column empty: source card must be a King
    /^\([6-9]\)\([0-6]\)\(.*f\1\)\([mzMZ]\)\(.*v\2\)\(~.*w0\)/ {
      s//\3\5\4\6/
      b display
    }
    b fallback
  }

  # Column to column
  /^[awsedrf]\{2\}$/ {
    y/awsedrf/0123456/
    G
    s/\n//g
    # Move left to right, normal case: use matching pattern
    /^\([0-6]\)\([0-6]\)\(.*v\1[^~]*\)\([^~]\)\([^~]*\)\(.*v\2[^~]*\)\([^~]\)\(~.*m0.*\7.\{12\}\(.\{28\}\)*\4.*~\)/ {
      s//\3\6\7\4\5\8/
      b colcheck
    }
    # Move right to left, normal case: use matching pattern
    /^\([0-6]\)\([0-6]\)\(.*v\2[^~]*\)\([^~]\)\(~.*v\1[^~]*\)\([^~]\)\([^~]*\)\(.*m0.*\4.\{12\}\(.\{28\}\)*\6.*~\)/ {
      s//\3\4\6\7\5\8/
      b colcheck
    }
    # Move left to right, empty target: source card must be a King
    /^\([0-6]\)\([0-6]\)\(.*v\1[^~]*\)\([mzMZ]\)\([^~]*\)\(.*v\2\)\(~\)/ {
      s//\3\6\4\5\7/
      b colcheck
    }
    # Move right to left, empty target: source card must be a King
    /^\([0-6]\)\([0-6]\)\(.*v\2\)\(~.*v\1[^~]*\)\([mzMZ]\)\([^~]*\)/ {
      s//\3\5\6\4/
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
# Check if a move leaves a column with no visible card on top, and flip a card
# if needed.
#
:colcheck
  s/\(~h[^~][^~]*\)\([^~]\)\(~v.\)~/\1\3\2~/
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
  /f6m.*f7z.*f8M.*f9Z/ {
    s/^[^~]*~/[107;91mWin![0m~/
  }
  # Remove saved input
  s/~[^~]*$/~/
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
  s/^[^~]*~\(.*\)s1.*$/\1/
  # Foundations: empty foundations are given their own codes `6`-`9`.
  s/\(f[6-9][^~]\)[^~]*/\1/g
  s/f\([6-9]\)~/f\1\1~/g
  # Columns: empty columns are marked
  s/\(h.~v.\)~/\10~/g
  # Hidden columns: group by threes
  s/\(h[0-6]\)[a-zA-Z]\{3\}/\13/g
  s/\(h[0-6][0-6]*\)[a-zA-Z]\{3\}/\13/g
  s/\(h[0-6][0-6]*\)[a-zA-Z]\{2\}/\12/g
  s/\(h[0-6][0-6]*\)[a-zA-Z]/\11/g
  # Merge columns
  s/h\([0-6]\)\([^~]*\)~v.\([^~]*\)/c\1\2\3/g
  # Stock
  s/s0~/s00~/
  s/s0[a-zA-Z]~/s01~/
  s/s0[a-zA-Z]\{2\}~/s02~/
  s/s0[a-zA-Z]\{3\}~/s03~/
  s/s0[a-zA-Z]\{4\}[^~]*~/s04~/
#
# #### Step 2: Add display on top of pattern space
#
  # Last row
  s/^/                  c4 c5 c6      ~/
  # Rest of rows
  s/^/                                ~  ss  c0 c1 c2 c3 c4 c5 c6  f6  ~  ww  c0 c1 c2 c3 c4 c5 c6  f7  ~  ww  c0 c1 c2 c3 c4 c5 c6  f8  ~  ww  c0 c1 c2 c3 c4 c5 c6  f9  ~==========/
  s/=/      c0 c1 c2 c3 c4 c5 c6      ~/g
#
# #### Step 3: Fill in display with sprite codes
#
  # Stock
  s/ss\(.*\)s0\(.\)~/\2\1/
  # Wastepile: take first three in reverse order
  s/ww\(.*w0[^~]\{2\}\)\([^~]\)/\2\1/
  s/ww\(.*w0[^~]\)\([^~]\)/\2\1/
  s/ww\(.*w0\)\([^~]\)/\2\1/
  s/ww/  /g
  s/w0[^~]*~//
  # Foundations all in one go
  s/f6\(.*\)f7\(.*\)f8\(.*\)f9\(.*\)f6\(.\)~f7\(.\)~f8\(.\)~f9\(.\)~/\5\1\6\2\7\3\8\4/
  # Columns
  :loopc
    s/\(c[0-6]\)\(.*\)\1\([^~ ]\)/\3\2\1/
  t loopc
  s/c[0-6] /   /g
  s/c[0-6]~//g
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
  y/012346789/.-=≡#♥♠♦♣/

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

  # Move cursor up: 1 line for the first input, more for following inputs
  1 s/^/[1A/
  1 !s/^/[1A[2K[16A/
#
# Once reaching the end of the file, the display string is copied to the
# terminal.
#
# About this repository
# ---------------------
#
# This repository was written by Isaac Ren in July 2026.
#
# The [README](README.md) and [license](LICENSE) were generated from the source
# file [`seditaire.sed`](seditaire.sed) by the following shell script:
# ```sh
# sed '1d;s/^##* /#/;H;/^#/!d;s/.*//;x;s/..*\n/```sed&```\
# \
# /;s/\n#//' seditaire.sed > README.md
# sed 's/^##     //;t
# d' seditaire.sed > LICENSE
# ```
#
# [^1]: See this
#   [Wikipedia article](https://en.wikipedia.org/wiki/Gilbert%E2%80%93Shannon%E2%80%93Reeds_model)
#   for a general reference about the model for riffle shuffling and some
#   heuristics for doing 7 shuffles. I chose to do 8 because our source of RNG
#   is not so good, and I'm also not sure why a TV distance of ~1/3 is
#   considered good enough.  
#   Regarding the randomness of Rule 30 on a cellular automaton whose cells
#   wrap around, I was not able to find a good reference. The effect of the
#   implementation seems good (read: random) enough, and the number of
#   Solitaire games that one plays in a lifetime is surely insignificant
#   compared to 52!. Therefore, an algorithm that is not likely to repeat
#   itself should be good enough, even if it is not uniformly random.