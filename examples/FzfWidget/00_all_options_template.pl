#!/usr/bin/perl

# Example 00 — Complete options template.
#
# This file lists every available configuration option with a comment
# explaining its purpose, type, and default value. Use it as a reference
# when building a new widget. Remove or comment out any option you don't
# need — all options have sensible defaults.
#
# Run: perl 00_all_options_template.pl
# Items are taken from stdin if available, otherwise a built-in list is used.

use strict ;
use warnings ;
use lib '../lib' ;
use Gtk3 -init ;
use Gtk3::FzfWidget ;

Gtk3->init() ;

# ---- Items ---------------------------------------------------------------
# Can be an arrayref of strings, or a coderef returning one.
# The coderef form is useful for lazy/expensive item generation.

my @items ;

if (!-t STDIN)
	{
	# Read from stdin if it is not a terminal
	chomp(@items = <STDIN>) ;
	}
else
	{
	@items = map { "item $_" } 1 .. 30 ;
	}

# ---- Window --------------------------------------------------------------

my $win = Gtk3::Window->new('toplevel') ;
$win->set_title('00 - all options template') ;
$win->signal_connect(destroy => sub { Gtk3->main_quit() }) ;

# ---- Widget --------------------------------------------------------------

my $widget = Gtk3::FzfWidget->new(

	# items: arrayref of strings OR coderef returning arrayref
	items  => \@items,

	# layout: order of widget slots — any permutation of the available names.
	# Available slots: 'query', 'list', 'header' (header only if header is set).
	# Default: [qw(query list)] or [qw(header query list)] when header is set.
	layout => [qw(query list)],

	config =>
		{
		# ------------------------------------------------------------------
		# Behaviour
		# ------------------------------------------------------------------

		# initial_query: string pre-filled in the search entry at startup.
		# Default: ''
		initial_query     => '',

		# initial_selection: arrayref of original item indices to pre-select.
		# Only meaningful in multi mode. Default: []
		initial_selection => [],

		# highlight: show matched character positions in match_fg color.
		# Default: 1
		highlight         => 1,

		# multi: enable multi-select mode; Tab or click toggles items.
		# Default: 0
		multi             => 0,

		# ansi: interpret ANSI SGR escape codes in item text as colors.
		# Default: 0
		ansi              => 0,

		# fzf_opts: extra command-line options passed to fzf verbatim.
		# Default: []
		fzf_opts          => [],

		# search_mode: 'fuzzy' (default), 'exact', or 'prefix'.
		# Default: 'fuzzy'
		search_mode       => 'fuzzy',

		# wrap_cursor: cursor wraps at top and bottom of list.
		# Default: 0
		wrap_cursor       => 0,

		# show_buttons: show the OK and Close buttons.
		# Default: 1
		show_buttons      => 1,

		# show_status: show the match/total counter in the bottom bar.
		# Default: 1
		show_status       => 1,

		# ------------------------------------------------------------------
		# Timing and network
		# ------------------------------------------------------------------

		# start_delay_ms: ms to wait after spawning fzf before connecting.
		# Increase if fzf is slow to start on your system. Default: 100
		start_delay_ms    => 100,

		# poll_ms: background poll interval in ms.
		# Only triggers a refresh when match or total count changes. Default: 1000
		poll_ms           => 1000,

		# port: TCP port for fzf --listen. undef = OS assigns a free port.
		# Default: undef
		port              => undef,

		# debounce_table: maps total item count thresholds to debounce ms.
		# undef = use the built-in default table. Custom example below.
		# Default: undef (uses [[500,30],[2000,100],[10000,200],[100000,350],[undef,500]])
		debounce_table    => undef,

		# ------------------------------------------------------------------
		# Appearance
		# ------------------------------------------------------------------

		# font_family: font for the list and search entry.
		# Default: 'Monospace'
		font_family        => 'Monospace',

		# font_size: font size in points for list and entry.
		# Default: 15
		font_size          => 15,

		# tab_width: tab stop interval in characters.
		# Default: 8
		tab_width          => 8,

		# width: window width in pixels, 'half_screen', or 'full_screen'.
		# Default: 'half_screen'
		width              => 'half_screen',

		# height: window height in pixels or 'full_screen'.
		# Default: 'full_screen'
		height             => 'full_screen',

		# min_height: minimum window height in pixels. Default: undef
		min_height         => undef,

		# max_height: maximum window height in pixels or 'screen'.
		# Default: 'screen'
		max_height         => 'screen',

		# border_width: padding around the widget in pixels.
		# The window background shows through as the visible border.
		# Default: 2
		border_width       => 2,

		# theme: built-in color theme name.
		# One of: 'normal', 'dark', 'solarized-dark', 'solarized-light'.
		# Default: 'normal'
		theme              => 'normal',

		# header: static label text. When set, the header slot is added
		# to the layout automatically. Default: undef (no header shown)
		header             => undef,

		# header_font_family: font for the header label.
		# Should match font_family for column alignment. Default: undef
		header_font_family => undef,

		# header_font_size: font size for the header label in points.
		# Should match font_size for column alignment. Default: undef
		header_font_size   => undef,

		# info_height: height in pixels of the hover info area.
		# Only shown when on_hover is set. Default: 60
		info_height        => 60,

		# image_max_width: max thumbnail width in pixels. Default: 64
		image_max_width    => 64,

		# image_max_height: max thumbnail height in pixels. Default: 64
		image_max_height   => 64,

		# row_striping: arrayref of CSS color strings cycling across rows.
		# undef = no striping. Example: ['#1e1e1e', '#252526']
		# Default: undef
		row_striping       => undef,

		# status_format: custom status bar text.
		# A sprintf string receiving ($match_count, $total_count, $selected_count),
		# or a coderef with the same args. Default: undef (uses built-in format)
		status_format      => undef,

		# ------------------------------------------------------------------
		# Functions
		# ------------------------------------------------------------------

		# transform_fn: ($text) -> $display_text
		# Rewrites how items look in the list without changing what is returned
		# on confirm. The original text is stored separately and returned.
		# Default: undef
		transform_fn       => undef,

		# image_fn: ($text, $index) -> $pixbuf_or_undef
		# Called for every row after each full refresh. Return a Gtk3::Gdk::Pixbuf
		# or undef. If any row returns a pixbuf, the image column appears.
		# Default: undef
		image_fn           => undef,

		# position_fn: ($text, $query) -> \@indices
		# Override the fuzzy match position finder. Return arrayref of character
		# indices in $text to highlight. Default: undef (uses built-in algorithm)
		position_fn        => undef,

		# ------------------------------------------------------------------
		# Colors — all CSS color strings, undef = use theme default
		# ------------------------------------------------------------------

		colors =>
			{
			widget_fg            => undef,  # list text color
			widget_bg            => undef,  # list background
			entry_fg             => undef,  # search entry text
			entry_bg             => undef,  # search entry background
			match_fg             => undef,  # matched character foreground
			match_bg             => undef,  # matched character background
			cursor_fg            => undef,  # current row text
			cursor_bg            => undef,  # current row background
			checkbox_fg          => undef,  # checkbox column (multi only)
			checkbox_bg          => undef,  # checkbox background
			checkbox_selected_fg => undef,  # checked checkbox foreground
			checkbox_selected_bg => undef,  # checked checkbox background
			border_color         => undef,  # window border (needs border_width > 0)
			header_fg            => undef,  # header label text
			header_bg            => undef,  # header label background
			info_fg              => undef,  # info area text
			info_bg              => undef,  # info area background
			},

		# ------------------------------------------------------------------
		# Keybindings — strings like 'ctrl+o', 'return', 'escape', 'tab'
		# ------------------------------------------------------------------

		keybindings =>
			{
			confirm      => 'ctrl+o',   # confirm selection
			confirm2     => 'return',   # alternate confirm
			cancel       => 'escape',   # cancel and close
			focus_entry  => 'ctrl+q',   # move focus to search entry
			clear_query  => 'ctrl+u',   # clear the search query
			select_all   => 'ctrl+a',   # select all (multi only)
			deselect_all => 'ctrl+d',   # deselect all (multi only)
			toggle       => 'tab',      # toggle item (multi only)
			},

		# ------------------------------------------------------------------
		# Callbacks
		# ------------------------------------------------------------------

		# on_confirm: ($widget, $selections, $query)
		#   $selections — arrayref of [$text, $original_index] pairs
		#   $query      — search string at time of confirm
		on_confirm => sub
			{
			my ($w, $sel, $query) = @_ ;
			print "$_->[0]\n" for @$sel ;
			Gtk3->main_quit() ;
			},

		# on_cancel: ($widget)
		#   Called when the user closes without confirming.
		on_cancel  => sub { Gtk3->main_quit() },

		# on_error: ($widget, $message)
		#   Called when fzf fails to start or crashes after all retries.
		on_error   => sub
			{
			my ($w, $msg) = @_ ;
			warn "fzf error: $msg\n" ;
			Gtk3->main_quit() ;
			},

		# on_query_change: ($widget, $query)
		#   Called each time the search text changes.
		on_query_change => undef,

		# on_selection_change: ($widget, $selections, $changed_idx, $state, $text)
		#   $selections  — arrayref of all currently selected items
		#   $changed_idx — original index of the item just toggled
		#   $state       — 1 = just selected, 0 = just deselected
		#   $text        — text of the toggled item
		on_selection_change => undef,

		# on_hover: ($widget, $text, $index) -> $info_string
		#   Called when the mouse moves over a row.
		#   Return value is displayed in the info area below the list.
		#   The info area is only shown when this callback is set.
		on_hover   => undef,

		# on_ready: ($widget)
		#   Called when fzf has finished loading all items.
		on_ready   => undef,
		},
	) ;

$win->add($widget) ;
$win->show_all() ;
Gtk3->main() ;
