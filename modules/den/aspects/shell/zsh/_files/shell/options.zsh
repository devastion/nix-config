#!/usr/bin/env zsh

KEYTIMEOUT=10

WORDCHARS=''

setopt interactive_comments combining_chars magic_equal_subst
setopt no_beep no_list_beep no_flow_control ignore_eof

setopt auto_cd auto_pushd pushd_ignore_dups pushd_silent cd_silent

setopt extended_glob glob_dots numeric_glob_sort no_nomatch

setopt no_clobber clobber_empty rm_star_wait

setopt always_to_end complete_in_word

setopt long_list_jobs no_bg_nice no_check_jobs no_hup
