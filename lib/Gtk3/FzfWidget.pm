package Gtk3::FzfWidget ;

use strict ;
use warnings ;
use utf8 ;
use Encode qw(decode_utf8 is_utf8) ;
use Gtk3 ;
use Glib::Object::Subclass 'Gtk3::Box' ;
use Gtk3::FzfWidget::Process ;
use Gtk3::FzfWidget::Layout ;
use Gtk3::FzfWidget::Messages qw(msg
	MSG_LOADING
	MSG_MATCH_COUNT
	MSG_PLACEHOLDER) ;

our $VERSION = '0.01' ;

my $widget_seq = 0 ;

my @DEFAULT_DEBOUNCE_TABLE =
	(
	[    500,  30],
	[   2000, 100],
	[  10000, 200],
	[ 100000, 350],
	[  undef, 500],
	) ;

my %SOL =
	(
	base03  => '#002b36',
	base02  => '#073642',
	base01  => '#586e75',
	base00  => '#657b83',
	base0   => '#839496',
	base1   => '#93a1a1',
	base2   => '#eee8d5',
	base3   => '#fdf6e3',
	yellow  => '#b58900',
	orange  => '#cb4b16',
	blue    => '#268bd2',
	) ;

my %THEMES =
	(
	normal =>
		{
		widget_fg            => undef,
		widget_bg            => undef,
		entry_fg             => undef,
		entry_bg             => undef,
		match_fg             => '#f39c12',
		match_bg             => undef,
		checkbox_fg          => undef,
		checkbox_bg          => undef,
		checkbox_selected_fg => '#ff0000',
		checkbox_selected_bg => undef,
		cursor_fg            => '#ffffff',
		cursor_bg            => '#2d6db5',
		border_color         => undef,
		header_fg            => undef,
		header_bg            => undef,
		info_fg              => undef,
		info_bg              => undef,
		},
	dark =>
		{
		widget_fg            => '#ffffff',
		widget_bg            => '#1e1e1e',
		entry_fg             => '#ffffff',
		entry_bg             => '#252526',
		match_fg             => '#f39c12',
		match_bg             => undef,
		checkbox_fg          => '#ffffff',
		checkbox_bg          => undef,
		checkbox_selected_fg => '#ff4444',
		checkbox_selected_bg => undef,
		cursor_fg            => '#ffffff',
		cursor_bg            => '#264f78',
		border_color         => '#3c3c3c',
		header_fg            => '#cccccc',
		header_bg            => '#252526',
		info_fg              => '#aaaaaa',
		info_bg              => '#252526',
		},
	'solarized-dark' =>
		{
		widget_fg            => $SOL{base0},
		widget_bg            => $SOL{base03},
		entry_fg             => $SOL{base0},
		entry_bg             => $SOL{base02},
		match_fg             => $SOL{yellow},
		match_bg             => undef,
		checkbox_fg          => $SOL{base1},
		checkbox_bg          => undef,
		checkbox_selected_fg => $SOL{orange},
		checkbox_selected_bg => undef,
		cursor_fg            => $SOL{base03},
		cursor_bg            => $SOL{blue},
		border_color         => $SOL{base02},
		header_fg            => $SOL{base1},
		header_bg            => $SOL{base02},
		info_fg              => $SOL{base01},
		info_bg              => $SOL{base02},
		},
	'solarized-light' =>
		{
		widget_fg            => $SOL{base00},
		widget_bg            => $SOL{base3},
		entry_fg             => $SOL{base00},
		entry_bg             => $SOL{base2},
		match_fg             => $SOL{yellow},
		match_bg             => undef,
		checkbox_fg          => $SOL{base01},
		checkbox_bg          => undef,
		checkbox_selected_fg => $SOL{orange},
		checkbox_selected_bg => undef,
		cursor_fg            => $SOL{base3},
		cursor_bg            => $SOL{blue},
		border_color         => $SOL{base2},
		header_fg            => $SOL{base01},
		header_bg            => $SOL{base2},
		info_fg              => $SOL{base00},
		info_bg              => $SOL{base2},
		},
	) ;

my %DEFAULTS =
	(
	fzf_opts             => [],
	ansi                 => 0,
	highlight            => 1,
	multi                => 0,
	poll_ms              => 1000,
	start_delay_ms       => 100,
	port                 => undef,
	initial_query        => '',
	initial_selection    => [],
	font_family          => 'Monospace',
	font_size            => 15,
	tab_width            => 8,
	width                => 'half_screen',
	height               => 'full_screen',
	min_height           => undef,
	max_height           => 'screen',
	border_width         => 2,
	theme                => 'normal',
	search_mode          => 'fuzzy',
	wrap_cursor          => 0,
	show_buttons         => 1,
	show_status          => 1,
	header               => undef,
	header_font_family   => undef,
	header_font_size     => undef,
	position_fn          => undef,
	info_height          => 60,
	image_max_width      => 64,
	image_max_height     => 64,
	debounce_table       => undef,
	status_format        => undef,
	row_striping         => undef,
	transform_fn         => undef,
	image_fn             => undef,
	on_confirm           => undef,
	on_cancel            => undef,
	on_error             => undef,
	on_query_change      => undef,
	on_selection_change  => undef,
	on_hover             => undef,
	on_ready             => undef,
	keybindings          =>
		{
		confirm      => 'ctrl+o',
		confirm2     => 'return',
		cancel       => 'escape',
		focus_entry  => 'ctrl+q',
		clear_query  => 'ctrl+u',
		select_all   => 'ctrl+a',
		deselect_all => 'ctrl+d',
		toggle       => 'tab',
		},
	colors               =>
		{
		widget_fg            => undef,
		widget_bg            => undef,
		entry_fg             => undef,
		entry_bg             => undef,
		match_fg             => '#f39c12',
		match_bg             => undef,
		checkbox_fg          => undef,
		checkbox_bg          => undef,
		checkbox_selected_fg => '#ff0000',
		checkbox_selected_bg => undef,
		cursor_fg            => '#ffffff',
		cursor_bg            => '#2d6db5',
		border_color         => undef,
		header_fg            => undef,
		header_bg            => undef,
		info_fg              => undef,
		info_bg              => undef,
		},
	) ;

# ------------------------------------------------------------------------------

sub new
{
my ($class, %args) = @_ ;

my $config = $args{config} // {} ;

my $self = Glib::Object::new($class) ;
$self->set_orientation('vertical') ;
$self->set_spacing(0) ;

$self->{instance_id}           = ++$widget_seq ;
$self->{process}               = undef ;
$self->{layout_obj}            = undef ;
$self->{entry}                 = undef ;
$self->{tree_view}             = undef ;
$self->{list_store}            = undef ;
$self->{scroll_win}            = undef ;
$self->{status_label}          = undef ;
$self->{info_label}            = undef ;
$self->{header_label}          = undef ;
$self->{widget_box}            = undef ;
$self->{error_label}           = undef ;
$self->{ok_button}             = undef ;
$self->{close_button}          = undef ;
$self->{pixbuf_col}            = undef ;
$self->{bg_poll_timer}         = undef ;
$self->{debounce_timer}        = undef ;
$self->{query_buffer}          = undef ;
$self->{frozen}                = 0 ;
$self->{last_mc}               = undef ;
$self->{last_tc}               = undef ;
$self->{last_pos}              = -1 ;
$self->{last_match_indices}    = undef ;
$self->{last_query}            = undef ;
$self->{cached_matches}        = [] ;
$self->{local_pos}             = 0 ;
$self->{local_selected}        = {} ;
$self->{has_images}            = 0 ;

$self->{highlight}            = $config->{highlight}            // $DEFAULTS{highlight} ;
$self->{multi}                = $config->{multi}                // $DEFAULTS{multi} ;
$self->{poll_ms}              = $config->{poll_ms}              // $DEFAULTS{poll_ms} ;
$self->{fzf_opts}             = $config->{fzf_opts}             // $DEFAULTS{fzf_opts} ;
$self->{ansi}                 = $config->{ansi}                 // $DEFAULTS{ansi} ;
$self->{initial_query}        = $config->{initial_query}        // $DEFAULTS{initial_query} ;
$self->{initial_selection}    = $config->{initial_selection}    // $DEFAULTS{initial_selection} ;
$self->{start_delay_ms}       = $config->{start_delay_ms}       // $DEFAULTS{start_delay_ms} ;
$self->{port}                 = $config->{port}                 // $DEFAULTS{port} ;
$self->{font_family}          = $config->{font_family}          // $DEFAULTS{font_family} ;
$self->{font_size}            = $config->{font_size}            // $DEFAULTS{font_size} ;
$self->{tab_width}            = $config->{tab_width}            // $DEFAULTS{tab_width} ;
$self->{width}                = $config->{width}                // $DEFAULTS{width} ;
$self->{height}               = $config->{height}               // $DEFAULTS{height} ;
$self->{min_height}           = $config->{min_height}           // $DEFAULTS{min_height} ;
$self->{max_height}           = $config->{max_height}           // $DEFAULTS{max_height} ;
$self->{border_width}         = $config->{border_width}         // $DEFAULTS{border_width} ;
$self->{search_mode}          = $config->{search_mode}          // $DEFAULTS{search_mode} ;
$self->{wrap_cursor}          = $config->{wrap_cursor}          // $DEFAULTS{wrap_cursor} ;
$self->{show_buttons}         = $config->{show_buttons}         // $DEFAULTS{show_buttons} ;
$self->{show_status}          = $config->{show_status}          // $DEFAULTS{show_status} ;
$self->{header}               = $config->{header}               // $DEFAULTS{header} ;
$self->{header_font_family}   = $config->{header_font_family}   // $DEFAULTS{header_font_family} ;
$self->{header_font_size}     = $config->{header_font_size}     // $DEFAULTS{header_font_size} ;
$self->{position_fn}          = $config->{position_fn}          // $DEFAULTS{position_fn} ;
$self->{info_height}          = $config->{info_height}          // $DEFAULTS{info_height} ;
$self->{image_max_width}      = $config->{image_max_width}      // $DEFAULTS{image_max_width} ;
$self->{image_max_height}     = $config->{image_max_height}     // $DEFAULTS{image_max_height} ;
$self->{debounce_table}       = $config->{debounce_table}       // $DEFAULTS{debounce_table} ;
$self->{status_format}        = $config->{status_format}        // $DEFAULTS{status_format} ;
$self->{row_striping}         = $config->{row_striping}         // $DEFAULTS{row_striping} ;
$self->{transform_fn}         = $config->{transform_fn}         // $DEFAULTS{transform_fn} ;
$self->{image_fn}             = $config->{image_fn}             // $DEFAULTS{image_fn} ;
$self->{on_confirm}           = $config->{on_confirm}           // $DEFAULTS{on_confirm} ;
$self->{on_cancel}            = $config->{on_cancel}            // $DEFAULTS{on_cancel} ;
$self->{on_error}             = $config->{on_error}             // $DEFAULTS{on_error} ;
$self->{on_query_change}      = $config->{on_query_change}      // $DEFAULTS{on_query_change} ;
$self->{on_selection_change}  = $config->{on_selection_change}  // $DEFAULTS{on_selection_change} ;
$self->{on_hover}             = $config->{on_hover}             // $DEFAULTS{on_hover} ;
$self->{on_ready}             = $config->{on_ready}             // $DEFAULTS{on_ready} ;

# Merge keybindings: user overrides on top of defaults
my $ukb = $config->{keybindings} // {} ;
my $dkb = $DEFAULTS{keybindings} ;
$self->{keybindings} =
	{
	confirm      => $ukb->{confirm}      // $dkb->{confirm},
	confirm2     => $ukb->{confirm2}     // $dkb->{confirm2},
	cancel       => $ukb->{cancel}       // $dkb->{cancel},
	focus_entry  => $ukb->{focus_entry}  // $dkb->{focus_entry},
	clear_query  => $ukb->{clear_query}  // $dkb->{clear_query},
	select_all   => $ukb->{select_all}   // $dkb->{select_all},
	deselect_all => $ukb->{deselect_all} // $dkb->{deselect_all},
	toggle       => $ukb->{toggle}       // $dkb->{toggle},
	} ;

my $theme_name = $config->{theme} // $DEFAULTS{theme} ;
my $theme      = $THEMES{$theme_name}
	or die "Unknown theme '$theme_name'. Valid themes: "
		. join(', ', sort keys %THEMES) . "\n" ;

my $uc = $config->{colors} // {} ;
$self->{colors} =
	{
	widget_fg            => $uc->{widget_fg}            // $theme->{widget_fg},
	widget_bg            => $uc->{widget_bg}            // $theme->{widget_bg},
	entry_fg             => $uc->{entry_fg}             // $theme->{entry_fg},
	entry_bg             => $uc->{entry_bg}             // $theme->{entry_bg},
	match_fg             => $uc->{match_fg}             // $theme->{match_fg},
	match_bg             => $uc->{match_bg}             // $theme->{match_bg},
	checkbox_fg          => $uc->{checkbox_fg}          // $theme->{checkbox_fg},
	checkbox_bg          => $uc->{checkbox_bg}          // $theme->{checkbox_bg},
	checkbox_selected_fg => $uc->{checkbox_selected_fg} // $theme->{checkbox_selected_fg},
	checkbox_selected_bg => $uc->{checkbox_selected_bg} // $theme->{checkbox_selected_bg},
	cursor_fg            => $uc->{cursor_fg}            // $theme->{cursor_fg},
	cursor_bg            => $uc->{cursor_bg}            // $theme->{cursor_bg},
	border_color         => $uc->{border_color}         // $theme->{border_color},
	header_fg            => $uc->{header_fg}            // $theme->{header_fg},
	header_bg            => $uc->{header_bg}            // $theme->{header_bg},
	info_fg              => $uc->{info_fg}              // $theme->{info_fg},
	info_bg              => $uc->{info_bg}              // $theme->{info_bg},
	} ;

# Parse keybindings into lookup structure for fast matching
$self->{_kb_map} = _parse_keybindings($self->{keybindings}) ;

my $default_layout = defined $self->{header}
	? [qw(header query list)]
	: [qw(query list)] ;

$self->_build_ui($args{layout} // $default_layout) ;
$self->_start_fzf($args{items} // []) ;

return $self ;
}

# ------------------------------------------------------------------------------
# Parse keybinding strings like 'ctrl+o', 'return', 'escape'
# into { keyval => N, ctrl => bool, shift => bool }

sub _parse_keybindings
{
my ($kb) = @_ ;

my %map ;

for my $action (keys %$kb)
	{
	my $spec  = lc($kb->{$action} // '') ;
	my $ctrl  = ($spec =~ s/ctrl\+//) ;
	my $shift = ($spec =~ s/shift\+//) ;

	my %key_names =
		(
		'return'    => Gtk3::Gdk::KEY_Return,
		'kp_enter'  => Gtk3::Gdk::KEY_KP_Enter,
		'escape'    => Gtk3::Gdk::KEY_Escape,
		'tab'       => Gtk3::Gdk::KEY_Tab,
		'home'      => Gtk3::Gdk::KEY_Home,
		'end'       => Gtk3::Gdk::KEY_End,
		'page_up'   => Gtk3::Gdk::KEY_Page_Up,
		'page_down' => Gtk3::Gdk::KEY_Page_Down,
		'up'        => Gtk3::Gdk::KEY_Up,
		'down'      => Gtk3::Gdk::KEY_Down,
		) ;

	my $keyval = $key_names{$spec} ;

	unless (defined $keyval)
		{
		# Single character key
		$keyval = Gtk3::Gdk::unicode_to_keyval(ord($spec)) if length($spec) == 1 ;
		}

	next unless defined $keyval ;

	$map{$action} =
		{
		keyval => $keyval,
		ctrl   => $ctrl  ? 1 : 0,
		shift  => $shift ? 1 : 0,
		} ;
	}

return \%map ;
}

# ------------------------------------------------------------------------------

sub _kb_matches
{
my ($self, $action, $keyval, $ctrl, $shift) = @_ ;

my $kb = $self->{_kb_map}{$action} or return 0 ;

return $keyval == $kb->{keyval}
	&& ($ctrl  ? 1 : 0) == $kb->{ctrl}
	&& ($shift ? 1 : 0) == $kb->{shift} ;
}

# ------------------------------------------------------------------------------

sub _debounce_ms
{
my ($self) = @_ ;

my $tc    = $self->{last_tc} // 0 ;
my $table = $self->{debounce_table} // \@DEFAULT_DEBOUNCE_TABLE ;

for my $row (@$table)
	{
	my ($threshold, $ms) = @$row ;
	return $ms if !defined $threshold || $tc <= $threshold ;
	}

return 500 ;
}

# ------------------------------------------------------------------------------

sub _build_ui
{
my ($self, $layout_slots) = @_ ;

my $id      = $self->{instance_id} ;
my $c       = $self->{colors} ;
my $tv_name = "fzf-list-$id" ;
my $wb_name = "fzf-wb-$id" ;
my $bb_name = "fzf-bb-$id" ;
my $sl_name = "fzf-status-$id" ;
my $hl_name = "fzf-header-$id" ;
my $il_name = "fzf-info-$id" ;

$self->{error_label} = Gtk3::Label->new('') ;
$self->{error_label}->set_line_wrap(1) ;
$self->{error_label}->set_justify('center') ;
$self->{error_label}->set_no_show_all(1) ;

$self->{widget_box} = Gtk3::Box->new('vertical', 0) ;
$self->{widget_box}->set_name($wb_name) ;

$self->{entry} = Gtk3::Entry->new() ;
$self->{entry}->set_placeholder_text(msg(MSG_PLACEHOLDER)) ;

my @css ;

# Entry colors
if ($c->{entry_fg} || $c->{entry_bg} || $self->{font_family} || $self->{font_size})
	{
	my @p ;
	push @p, "color: $c->{entry_fg}"            if $c->{entry_fg} ;
	push @p, "background-color: $c->{entry_bg}" if $c->{entry_bg} ;
	push @p, "font-family: $self->{font_family}" if $self->{font_family} ;
	push @p, "font-size: $self->{font_size}pt"   if $self->{font_size} ;
	push @css, "entry { " . join(' ; ', @p) . " }" ;
	}

# Treeview colors — scoped to instance name to avoid bleeding
if ($c->{widget_bg} || $c->{widget_fg} || $self->{font_family} || $self->{font_size})
	{
	my @p ;
	push @p, "color: $c->{widget_fg}"            if $c->{widget_fg} ;
	push @p, "background-color: $c->{widget_bg}" if $c->{widget_bg} ;
	push @p, "font-family: $self->{font_family}"  if $self->{font_family} ;
	push @p, "font-size: $self->{font_size}pt"    if $self->{font_size} ;
	push @css, "#$tv_name { " . join(' ; ', @p) . " }" ;
	}

# Widget box and bottom bar background
push @css, "#$wb_name { background-color: $c->{widget_bg} }" if $c->{widget_bg} ;
push @css, "#$bb_name { background-color: $c->{widget_bg} ; margin: 0 ; padding: 0 }" if $c->{widget_bg} ;

# Status label color
push @css, "#$sl_name { color: $c->{widget_fg} }" if $c->{widget_fg} ;

# Header colors and font
if ($c->{header_bg} || $c->{header_fg}
	|| $self->{header_font_family} || $self->{header_font_size})
	{
	my @p ;
	push @p, "color: $c->{header_fg}"                        if $c->{header_fg} ;
	push @p, "background-color: $c->{header_bg}"             if $c->{header_bg} ;
	push @p, "font-family: $self->{header_font_family}"       if $self->{header_font_family} ;
	push @p, "font-size: $self->{header_font_size}pt"         if $self->{header_font_size} ;
	push @css, "#$hl_name { " . join(' ; ', @p) . " }" ;
	}

# Info area colors
if ($c->{info_bg} || $c->{info_fg})
	{
	my @p ;
	push @p, "color: $c->{info_fg}"            if $c->{info_fg} ;
	push @p, "background-color: $c->{info_bg}" if $c->{info_bg} ;
	push @css, "#$il_name { " . join(' ; ', @p) . " }" ;
	}

# Checkbox selected colors
if ($c->{checkbox_selected_bg} || $c->{checkbox_selected_fg})
	{
	my @p ;
	push @p, "color: $c->{checkbox_selected_fg}"            if $c->{checkbox_selected_fg} ;
	push @p, "background-color: $c->{checkbox_selected_bg}" if $c->{checkbox_selected_bg} ;
	push @css, "#$tv_name check:checked { " . join(' ; ', @p) . " }" ;
	}

if (@css)
	{
	my $provider = Gtk3::CssProvider->new() ;
	$provider->load_from_data(join("\n", @css)) ;
	Gtk3::StyleContext::add_provider_for_screen(
		Gtk3::Gdk::Screen::get_default(),
		$provider,
		Gtk3::STYLE_PROVIDER_PRIORITY_APPLICATION,
		) ;
	}

# ListStore: col 0 = markup, col 1 = original index, col 2 = selected flag,
# col 3 = original text (for confirm), col 4 = pixbuf (may be undef)
$self->{list_store} = Gtk3::ListStore->new(
	'Glib::String', 'Glib::Int', 'Glib::Boolean',
	'Glib::String', 'Gtk3::Gdk::Pixbuf',
	) ;

$self->{tree_view} = Gtk3::TreeView->new_with_model($self->{list_store}) ;
$self->{tree_view}->set_name($tv_name) ;
$self->{tree_view}->set_headers_visible(0) ;
$self->{tree_view}->set_enable_search(0) ;
$self->{tree_view}->get_selection()->set_mode('single') ;

# Set row height via fixed-height mode when using images
if ($self->{image_fn})
	{
	$self->{tree_view}->set_fixed_height_mode(1) ;
	}

# Checkbox column (multi only)
if ($self->{multi})
	{
	my $toggle_col  = Gtk3::TreeViewColumn->new() ;
	my $toggle_cell = Gtk3::CellRendererToggle->new() ;
	$toggle_cell->set(activatable     => 0) ;
	$toggle_cell->set(cell_background => $c->{checkbox_bg}) if $c->{checkbox_bg} ;
	$toggle_col->pack_start($toggle_cell, 0) ;
	$toggle_col->add_attribute($toggle_cell, 'active', 2) ;
	$toggle_col->set_sizing('fixed') if $self->{image_fn} ;
	$self->{tree_view}->append_column($toggle_col) ;
	}

# Pixbuf column — created but hidden until image_fn confirms images exist
$self->{pixbuf_col} = Gtk3::TreeViewColumn->new() ;
my $pixbuf_cell     = Gtk3::CellRendererPixbuf->new() ;
$pixbuf_cell->set('width'  => $self->{image_max_width}) ;
$pixbuf_cell->set('height' => $self->{image_max_height}) ;
$self->{pixbuf_col}->pack_start($pixbuf_cell, 0) ;
$self->{pixbuf_col}->add_attribute($pixbuf_cell, 'pixbuf', 4) ;
$self->{pixbuf_col}->set_visible(0) ;  # hidden until first image appears
$self->{pixbuf_col}->set_sizing('fixed') if $self->{image_fn} ;
$self->{tree_view}->append_column($self->{pixbuf_col}) ;

# Text column
my $text_col  = Gtk3::TreeViewColumn->new() ;
my $text_cell = Gtk3::CellRendererText->new() ;

if ($self->{font_family} || $self->{font_size})
	{
	my $font_desc = '' ;
	$font_desc .= $self->{font_family}     if $self->{font_family} ;
	$font_desc .= ' ' . $self->{font_size} if $self->{font_size} ;
	$text_cell->set('font' => $font_desc) ;
	}

$text_col->pack_start($text_cell, 1) ;
$text_col->add_attribute($text_cell, 'markup', 0) ;
$text_col->set_expand(1) ;
$text_col->set_sizing('fixed') if $self->{image_fn} ;
$self->{tree_view}->append_column($text_col) ;

$self->{scroll_win} = Gtk3::ScrolledWindow->new(undef, undef) ;
$self->{scroll_win}->set_policy('never', 'automatic') ;
$self->{scroll_win}->add($self->{tree_view}) ;

# Status label
$self->{status_label} = Gtk3::Label->new('') ;
$self->{status_label}->set_name($sl_name) ;
$self->{status_label}->set_xalign(0) ;
my $sl_provider = Gtk3::CssProvider->new() ;
$sl_provider->load_from_data('label { font-size: 10pt }') ;
$self->{status_label}->get_style_context()->add_provider(
	$sl_provider, Gtk3::STYLE_PROVIDER_PRIORITY_APPLICATION) ;

# Info area (for on_hover output) — shown only when on_hover is set
if ($self->{on_hover})
	{
	$self->{info_label} = Gtk3::Label->new('') ;
	$self->{info_label}->set_name($il_name) ;
	$self->{info_label}->set_xalign(0) ;
	$self->{info_label}->set_line_wrap(1) ;
	$self->{info_label}->set_size_request(-1, $self->{info_height}) ;
	}

# Layout
$self->{layout_obj} = Gtk3::FzfWidget::Layout->new(slots => $layout_slots) ;

my %layout_widgets = (query => $self->{entry}, list => $self->{scroll_win}) ;

if (defined $self->{header})
	{
	my $htext = $self->{header} ;
	$htext    = decode_utf8($htext) unless is_utf8($htext) ;
	$self->{header_label} = Gtk3::Label->new($htext) ;
	$self->{header_label}->set_name($hl_name) ;
	$self->{header_label}->set_xalign(0) ;

	# Apply font via CSS — more portable than Pango API across GTK3 Perl versions
	if ($self->{header_font_family} || $self->{header_font_size})
		{
		my @hprops ;
		push @hprops, "font-family: $self->{header_font_family}" if $self->{header_font_family} ;
		push @hprops, "font-size: $self->{header_font_size}pt"   if $self->{header_font_size} ;
		my $hprovider = Gtk3::CssProvider->new() ;
		$hprovider->load_from_data("#$hl_name { " . join(' ; ', @hprops) . " }") ;
		$self->{header_label}->get_style_context()->add_provider(
			$hprovider, Gtk3::STYLE_PROVIDER_PRIORITY_APPLICATION) ;
		}

	$layout_widgets{header} = $self->{header_label} ;
	}

$self->{layout_obj}->build($self->{widget_box}, \%layout_widgets) ;

# Info area packed between list and bottom bar
if ($self->{on_hover})
	{
	$self->{widget_box}->pack_end($self->{info_label}, 0, 0, 0) ;
	}

# Buttons
$self->{ok_button}    = Gtk3::Button->new('OK') ;
$self->{close_button} = Gtk3::Button->new('Close') ;

my $btn_provider = Gtk3::CssProvider->new() ;
$btn_provider->load_from_data(
	'button { padding: 1px 4px ; min-height: 0 ; min-width: 0 } button label { padding: 0 }') ;

for my $btn ($self->{ok_button}, $self->{close_button})
	{
	$btn->get_style_context()->add_provider($btn_provider, 800) ;
	}

$self->{ok_button}->signal_connect(clicked => sub { $self->_confirm() }) ;
$self->{close_button}->signal_connect(clicked => sub { $self->_cancel() }) ;

# Bottom bar: status left, buttons right
my $bottom_bar = Gtk3::Box->new('horizontal', 4) ;
$bottom_bar->set_name($bb_name) ;

if ($self->{show_status})
	{
	$bottom_bar->pack_start($self->{status_label}, 1, 1, 0) ;
	}

if ($self->{show_buttons})
	{
	$bottom_bar->pack_end($self->{ok_button},    0, 0, 2) ;
	$bottom_bar->pack_end($self->{close_button}, 0, 0, 2) ;
	}

$self->{widget_box}->pack_end($bottom_bar, 0, 0, 0) ;

$self->pack_start($self->{widget_box},  1, 1, 0) ;
$self->pack_start($self->{error_label}, 0, 0, 0) ;

$self->_connect_signals() ;
$self->show_all() ;
$self->{error_label}->hide() ;
}

# ------------------------------------------------------------------------------

sub _connect_signals
{
my ($self) = @_ ;

$self->{entry}->signal_connect(changed => sub { $self->_on_entry_changed() }) ;

$self->{tree_view}->signal_connect(
	'row-activated',
	sub
		{
		my ($tv, $path, $col) = @_ ;

		# Double-click confirms the clicked row, not local_pos
		my $row   = $path->to_string() + 0 ;
		my $match = $self->{cached_matches}[$row] ;

		if ($match)
			{
			my $old_pos        = $self->{local_pos} ;
			$self->{local_pos} = $row ;
			$self->_redraw_rows($old_pos, $row) ;
			}

		$self->_confirm() ;
		},
	) ;

# Single click in multi mode toggles the clicked row.
# Clicking the checkbox, the text, or anywhere on the row all count.
if ($self->{multi})
	{
	$self->{tree_view}->signal_connect(
		'button-press-event',
		sub
			{
			my ($tv, $event) = @_ ;

			# Only act on single left-click; double-click is handled by row-activated
			return 0 unless $event->type eq 'button-press' ;
			return 0 unless $event->button == 1 ;

			my $x = int($event->x) ;
			my $y = int($event->y) ;

			my ($path, $col, $cx, $cy) = $tv->get_path_at_pos($x, $y) ;
			return 0 unless defined $path ;

			my $row   = $path->to_string() + 0 ;
			my $match = $self->{cached_matches}[$row] ;
			return 0 unless $match ;

			my $idx     = $match->{index} // 0 ;
			my $old_pos = $self->{local_pos} ;
			my $old_sel = { %{$self->{local_selected}} } ;

			# Toggle selection for clicked row
			if ($self->{local_selected}{$idx})
				{
				delete $self->{local_selected}{$idx} ;
				}
			else
				{
				$self->{local_selected}{$idx} = 1 ;
				}

			# Move cursor to clicked row
			$self->{local_pos} = $row ;
			$self->_redraw_rows($old_pos, $row) ;

			# Sync fzf
			my $action = ($row >= $old_pos) ? 'down' : 'up' ;
			my $steps  = abs($row - $old_pos) ;

			for (1 .. $steps)
				{
				$self->{process}->post_action($action) ;
				}

			$self->{process}->post_action('toggle') ;
			$self->_reset_bg_poll() ;
			$self->_update_status_label() ;

			$self->_maybe_fire_selection_change($old_sel, $idx, $self->{local_selected}{$idx} ? 1 : 0, $match->{text}) ;

			# Return 1 to prevent GTK from also triggering row-activated
			return 1 ;
			},
		) ;
	}

# Mouse motion for on_hover
if ($self->{on_hover})
	{
	$self->{tree_view}->add_events(['pointer-motion-mask']) ;
	$self->{tree_view}->signal_connect(
		'motion-notify-event',
		sub
			{
			my ($tv, $event) = @_ ;
			# get_path_at_pos uses bin-window coords.
			# In GTK3 Perl, motion-notify-event coords are already
			# relative to the bin window — use them directly.
			my $x = int($event->x) ;
			my $y = int($event->y) ;
			my ($path, $col, $cx, $cy) = $tv->get_path_at_pos($x, $y) ;
			return 0 unless defined $path ;
			my $row   = $path->to_string() + 0 ;
			my $match = $self->{cached_matches}[$row] ;
			return 0 unless $match ;
			my $info = $self->{on_hover}->($self, $match->{text}, $match->{index} // 0) ;
			$self->{info_label}->set_text($info // '') if $self->{info_label} ;
			return 0 ;
			},
		) ;
	}

$self->signal_connect(destroy => sub { $self->_cleanup() }) ;

$self->signal_connect(
	realize => sub
		{
		my $win = $self->get_toplevel() ;
		return unless $win && $win->isa('Gtk3::Window') ;

		my $screen = Gtk3::Gdk::Screen::get_default() ;
		my $sw     = $screen->get_width() ;
		my $sh     = $screen->get_height() ;

		my $w = $self->{width} ;
		my $h = $self->{height} ;

		$w = int($sw / 2) if !defined $w || $w eq 'half_screen' ;
		$h = $sh          if !defined $h || $h eq 'full_screen' ;
		$w = $sw          if defined $w  && $w eq 'full_screen' ;
		$w = $sw          if defined $w  && $w > $sw ;
		$h = $sh          if defined $h  && $h > $sh ;

		$h = $self->{min_height} if defined $self->{min_height} && $h < $self->{min_height} ;

		my $max_h = $self->{max_height} ;
		if (defined $max_h)
			{
			$max_h = $sh if $max_h eq 'screen' ;
			$h = $max_h  if $h > $max_h ;
			}

		$win->set_default_size($w, $h) ;
		$win->resize($w, $h) ;
		$win->set_border_width($self->{border_width}) if defined $self->{border_width} ;

		if ($self->{colors}{border_color} && $self->{border_width})
			{
			my $provider = Gtk3::CssProvider->new() ;
			$provider->load_from_data(
				"window { background-color: $self->{colors}{border_color} }") ;
			$win->get_style_context()->add_provider(
				$provider, Gtk3::STYLE_PROVIDER_PRIORITY_APPLICATION) ;
			}

		$win->signal_connect(
			'key-press-event',
			sub { $self->_on_window_key_press($_[1]) },
			) ;
		},
	) ;
}

# ------------------------------------------------------------------------------

sub _on_entry_changed
{
my ($self) = @_ ;

return if $self->{frozen} ;

if ($self->{loading})
	{
	$self->{query_buffer} = $self->{entry}->get_text() ;
	return ;
	}

Glib::Source->remove($self->{debounce_timer}) if $self->{debounce_timer} ;

my $ms = $self->_debounce_ms() ;

$self->{debounce_timer} = Glib::Timeout->add(
	$ms,
	sub
		{
		$self->{debounce_timer} = undef ;
		$self->_send_query() ;
		return 0 ;
		},
	) ;
}

# ------------------------------------------------------------------------------

sub _send_query
{
my ($self) = @_ ;

return unless $self->{process} ;

my $query = $self->{entry}->get_text() ;
$self->{process}->post_action("change-query($query)") ;
$self->_refresh() ;
$self->_reset_bg_poll() ;

$self->{on_query_change}->($self, $query) if $self->{on_query_change} ;
}

# ------------------------------------------------------------------------------

sub _on_window_key_press
{
my ($self, $event) = @_ ;

my $keyval = $event->keyval() ;
my $state  = ${$event->get_state()} ;
my $ctrl   = ($state & 4) ? 1 : 0 ;
my $shift  = ($state & 1) ? 1 : 0 ;

if ($self->_kb_matches('cancel', $keyval, $ctrl, $shift))
	{
	$self->_cancel() ;
	return 1 ;
	}

if ($self->_kb_matches('confirm', $keyval, $ctrl, $shift)
	|| $self->_kb_matches('confirm2', $keyval, $ctrl, $shift))
	{
	$self->_confirm() ;
	return 1 ;
	}

if ($self->_kb_matches('focus_entry', $keyval, $ctrl, $shift))
	{
	$self->{entry}->grab_focus() ;
	return 1 ;
	}

if ($self->_kb_matches('clear_query', $keyval, $ctrl, $shift))
	{
	$self->{entry}->set_text('') ;
	return 1 ;
	}

if ($self->_kb_matches('select_all', $keyval, $ctrl, $shift))
	{
	if ($self->{multi} && $self->{process})
		{
		$self->{process}->post_action('select-all') ;
		$self->_refresh() ;
		$self->_reset_bg_poll() ;
		}
	return 1 ;
	}

if ($self->_kb_matches('deselect_all', $keyval, $ctrl, $shift))
	{
	if ($self->{multi} && $self->{process})
		{
		$self->{process}->post_action('deselect-all') ;
		$self->_refresh() ;
		$self->_reset_bg_poll() ;
		}
	return 1 ;
	}

if ($keyval == Gtk3::Gdk::KEY_Down)
	{
	$self->_navigate(1) ;
	return 1 ;
	}

if ($keyval == Gtk3::Gdk::KEY_Up)
	{
	$self->_navigate(-1) ;
	return 1 ;
	}

if ($keyval == Gtk3::Gdk::KEY_Page_Down)
	{
	$self->_navigate(10) ;
	return 1 ;
	}

if ($keyval == Gtk3::Gdk::KEY_Page_Up)
	{
	$self->_navigate(-10) ;
	return 1 ;
	}

if ($ctrl && $keyval == Gtk3::Gdk::KEY_Home)
	{
	$self->_navigate(-9999) ;
	return 1 ;
	}

if ($ctrl && $keyval == Gtk3::Gdk::KEY_End)
	{
	$self->_navigate(9999) ;
	return 1 ;
	}

if ($self->{multi} && $self->_kb_matches('toggle', $keyval, $ctrl, $shift))
	{
	if ($self->{process})
		{
		my $matches = $self->{cached_matches} ;
		my $pos     = $self->{local_pos} ;
		my $match   = $matches->[$pos] ;

		if ($match)
			{
			my $idx     = $match->{index} // 0 ;
			my $old_sel = { %{$self->{local_selected}} } ;

			if ($self->{local_selected}{$idx})
				{ delete $self->{local_selected}{$idx} }
			else
				{ $self->{local_selected}{$idx} = 1 }

			my $count   = scalar @$matches ;
			my $new_pos = $pos + 1 ;

			if ($new_pos >= $count)
				{
				$new_pos = $self->{wrap_cursor} ? 0 : $count - 1 ;
				}

			$self->{local_pos} = $new_pos ;
			$self->_redraw_rows($pos, $new_pos) ;
			$self->_scroll_to($new_pos, $pos) ;

			$self->{process}->post_action('toggle') ;
			$self->{process}->post_action('down') ;
			$self->_reset_bg_poll() ;
			$self->_update_status_label() ;
			$self->_maybe_fire_selection_change($old_sel, $idx, $self->{local_selected}{$idx} ? 1 : 0, $match->{text}) ;
			}
		}
	return 1 ;
	}

return 0 ;
}

# ------------------------------------------------------------------------------

sub _navigate
{
my ($self, $delta) = @_ ;

return unless $self->{process} ;

my $matches = $self->{cached_matches} ;
my $count   = scalar @$matches ;
return unless $count ;

my $old_pos = $self->{local_pos} ;
my $new_pos = $old_pos + $delta ;

if ($self->{wrap_cursor})
	{
	$new_pos = $new_pos % $count ;
	$new_pos += $count if $new_pos < 0 ;
	}
else
	{
	$new_pos = 0          if $new_pos < 0 ;
	$new_pos = $count - 1 if $new_pos >= $count ;
	}

return if $new_pos == $old_pos ;

$self->{local_pos} = $new_pos ;
$self->_redraw_rows($old_pos, $new_pos) ;
$self->_scroll_to($new_pos, $old_pos) ;

my $action = $delta > 0 ? 'down' : 'up' ;
my $steps  = abs($new_pos - $old_pos) ;
$self->{process}->post_action($action) for 1 .. $steps ;

$self->_reset_bg_poll() ;
}

# ------------------------------------------------------------------------------

sub _scroll_to
{
my ($self, $new_pos, $old_pos) = @_ ;

my $cursor_path = Gtk3::TreePath->new_from_string("$new_pos") ;
my $going_down  = ($new_pos > $old_pos) ? 1 : 0 ;
my $row_align   = $going_down ? 1.0 : 0.0 ;

my ($vis_start, $vis_end) = $self->{tree_view}->get_visible_range() ;
my $vis_start_i = defined $vis_start ? $vis_start->to_string() + 0 : 0 ;
my $vis_end_i   = defined $vis_end   ? $vis_end->to_string()   + 0 : 0 ;

if ($new_pos < $vis_start_i || $new_pos > $vis_end_i)
	{
	$self->{tree_view}->scroll_to_cell($cursor_path, undef, 1, $row_align, 0.0) ;
	}
}

# ------------------------------------------------------------------------------

sub _redraw_rows
{
my ($self, @rows) = @_ ;

my $store   = $self->{list_store} ;
my $query   = $self->{entry}->get_text() ;
my $matches = $self->{cached_matches} ;
my $pos     = $self->{local_pos} ;
my $stripe  = $self->{row_striping} ;

for my $row (@rows)
	{
	my $path = Gtk3::TreePath->new_from_string("$row") ;
	my $iter = $store->get_iter($path) ;
	next unless defined $iter ;

	my $match     = $matches->[$row] // {} ;
	my $is_cursor = ($row == $pos) ? 1 : 0 ;
	my $text      = $match->{text} // '' ;
	my $stripe_bg = undef ;

	if ($stripe && !$is_cursor)
		{
		$stripe_bg = $stripe->[$row % scalar @$stripe] ;
		}

	my $display  = $self->{transform_fn}
		? ($self->{transform_fn}->($text) // $text)
		: $text ;
	my $idx      = $match->{index} // 0 ;
	my $ansi_src = ($self->{ansi} && defined $self->{_items_by_index})
		? ($self->{_items_by_index}{$idx} // $text)
		: $text ;

	my $markup = $self->_make_markup($display, $self->_get_positions($display, $query), $is_cursor, $stripe_bg, $ansi_src) ;
	$store->set($iter, 0, $markup) ;

	if ($self->{multi})
		{
		my $idx    = $match->{index} // 0 ;
		$store->set($iter, 2, ($self->{local_selected}{$idx} ? 1 : 0)) ;
		}
	}
}

# ------------------------------------------------------------------------------

sub _refresh
{
my ($self) = @_ ;

return unless $self->{process} ;
return if $self->{frozen} ;

my $state = $self->{process}->get_state() ;
return unless $state ;

my $mc = $state->{matchCount} // $state->{match_count} // 0 ;

if ($mc > 400)
	{
	my $offset  = 400 ;
	my $matches = $state->{matches} // [] ;

	while ($offset < $mc)
		{
		my $more = $self->{process}->get_more_matches($offset) ;
		last unless $more && @$more ;
		push @$matches, @$more ;
		$offset += 400 ;
		}

	$state->{matches} = $matches ;
	}

# Update local cache
$self->{cached_matches} = $state->{matches} // [] ;
$self->{local_pos}      = $state->{position} // 0 ;

if ($self->{multi} && $state->{selected})
	{
	my $sels = $state->{selected} ;
	my @raw  = ref $sels eq 'ARRAY' ? @$sels : values %$sels ;
	$self->{local_selected} = { map { $_->{index} => 1 } @raw } ;
	}

# Fetch images for all rows at once, decide if column should be visible
if ($self->{image_fn})
	{
	my $any_image = 0 ;

	for my $match (@{$self->{cached_matches}})
		{
		my $pb = $self->{image_fn}->($match->{text}, $match->{index} // 0) ;
		$match->{_pixbuf} = $pb ;
		$any_image = 1 if defined $pb ;
		}

	$self->{has_images} = $any_image ;
	$self->{pixbuf_col}->set_visible($any_image) ;
	}

$self->_update_list($state) ;
}

# ------------------------------------------------------------------------------

sub _confirm
{
my ($self) = @_ ;

return unless $self->{process} ;

$self->_stop_bg_poll() ;
$self->{process}->stop() ;
$self->{process} = undef ;

my @sel ;

if ($self->{multi} && %{$self->{local_selected}})
	{
	for my $match (@{$self->{cached_matches}})
		{
		my $idx = $match->{index} // 0 ;
		push @sel, [$match->{text}, $idx] if $self->{local_selected}{$idx} ;
		}
	}
else
	{
	my $pos   = $self->{local_pos} ;
	my $match = $self->{cached_matches}[$pos] ;
	@sel = ([$match->{text}, $match->{index} // 0]) if $match ;
	}

$self->{on_confirm}->($self, \@sel, $self->{entry}->get_text()) if $self->{on_confirm} ;
}

# ------------------------------------------------------------------------------

sub _cancel
{
my ($self) = @_ ;

$self->{on_cancel}->($self) if $self->{on_cancel} ;

my $win = $self->get_toplevel() ;
$win->destroy() if $win && $win->isa('Gtk3::Window') ;
}

# ------------------------------------------------------------------------------

sub _start_fzf
{
my ($self, $items) = @_ ;

$self->_set_loading(1) ;

my ($ok, $msg_or_ver) = Gtk3::FzfWidget::Process->check_fzf_version() ;

unless ($ok)
	{
	$self->_show_error($msg_or_ver) ;
	return ;
	}

my @extra_opts ;
push @extra_opts, '--exact'           if ($self->{search_mode} // '') eq 'exact' ;
push @extra_opts, '--prefix'          if ($self->{search_mode} // '') eq 'prefix' ;

$self->{process} = Gtk3::FzfWidget::Process->new(
	items  => $items,
	config =>
		{
		fzf_opts       => [@{$self->{fzf_opts}}, @extra_opts],
		ansi           => $self->{ansi},
		multi          => $self->{multi},
		start_delay_ms => $self->{start_delay_ms},
		port           => $self->{port},
		},
	on_ready => sub { $self->_on_process_ready() },
	on_error => sub { $self->_on_process_error($_[0]) },
	) ;

$self->{process}->start($self->{initial_query}) ;
}

# ------------------------------------------------------------------------------

sub _on_process_ready
{
my ($self) = @_ ;

$self->_set_loading(0) ;

if (defined $self->{query_buffer})
	{
	$self->{entry}->set_text($self->{query_buffer}) ;
	$self->{query_buffer} = undef ;
	$self->_send_query() ;
	}
elsif ($self->{initial_query} ne '')
	{
	# Show the initial query in the entry widget before sending it to fzf
	$self->{entry}->set_text($self->{initial_query}) ;
	$self->_send_query() ;
	}
else
	{
	$self->_refresh() ;
	}

# Apply initial_selection: navigate to each target row and send toggle.
# fzf does not support toggle-by-index directly; we must navigate there first.
# We do this after refresh so cached_matches is populated.
if (@{$self->{initial_selection}})
	{
	my $matches = $self->{cached_matches} ;

	for my $target_idx (@{$self->{initial_selection}})
		{
		# Find the row in the current match list that has this original index
		my $row = undef ;

		for my $i (0 .. $#$matches)
			{
			if (($matches->[$i]{index} // 0) == $target_idx)
				{
				$row = $i ;
				last ;
				}
			}

		next unless defined $row ;

		# Navigate fzf to that row then toggle
		my $delta = $row - $self->{local_pos} ;
		my $action = $delta >= 0 ? 'down' : 'up' ;

		for (1 .. abs($delta))
			{
			$self->{process}->post_action($action) ;
			}

		$self->{process}->post_action('toggle') ;
		$self->{local_selected}{$target_idx} = 1 ;
		$self->{local_pos} = $row ;
		}

	# Reset position to top after selections applied
	my $delta_back = $self->{local_pos} ;

	for (1 .. $delta_back)
		{
		$self->{process}->post_action('up') ;
		}

	$self->{local_pos} = 0 ;
	$self->_refresh() ;
	}

$self->_start_bg_poll() ;
$self->{entry}->grab_focus() ;
$self->{on_ready}->($self) if $self->{on_ready} ;
}

# ------------------------------------------------------------------------------

sub _on_process_error
{
my ($self, $error_msg) = @_ ;

$self->_show_error($error_msg) ;
$self->{on_error}->($self, $error_msg) if $self->{on_error} ;
}

# ------------------------------------------------------------------------------

sub _set_loading
{
my ($self, $loading) = @_ ;

$self->{loading} = $loading ;
$self->{scroll_win}->set_sensitive(!$loading) ;
$self->{ok_button}->set_sensitive(!$loading) if $self->{show_buttons} ;
$self->{status_label}->set_text(msg(MSG_LOADING)) if $loading && $self->{show_status} ;
}

# ------------------------------------------------------------------------------

sub _show_error
{
my ($self, $error_msg) = @_ ;

$self->_stop_bg_poll() ;
$self->{error_label}->set_text($error_msg) ;
$self->{widget_box}->hide() ;
$self->{error_label}->show() ;
}

# ------------------------------------------------------------------------------

sub _start_bg_poll
{
my ($self) = @_ ;

$self->_stop_bg_poll() ;

$self->{bg_poll_timer} = Glib::Timeout->add(
	$self->{poll_ms},
	sub
		{
		return 0 unless $self->{process} ;
		return 1 if $self->{frozen} ;

		my $state = $self->{process}->get_state() ;
		return 1 unless $state ;

		my $mc = $state->{matchCount} // $state->{match_count} // 0 ;
		my $tc = $state->{totalCount} // $state->{total_count} // 0 ;

		if (!defined $self->{last_mc}
			|| $mc != $self->{last_mc}
			|| $tc != $self->{last_tc})
			{
			$self->_refresh() ;
			}

		return 1 ;
		},
	) ;
}

# ------------------------------------------------------------------------------

sub _stop_bg_poll
{
my ($self) = @_ ;

if ($self->{bg_poll_timer})
	{
	Glib::Source->remove($self->{bg_poll_timer}) ;
	$self->{bg_poll_timer} = undef ;
	}
}

# ------------------------------------------------------------------------------

sub _reset_bg_poll { $_[0]->_start_bg_poll() }

# ------------------------------------------------------------------------------

sub _update_status_label
{
my ($self) = @_ ;

return unless $self->{show_status} ;

my $mc  = $self->{last_mc} // 0 ;
my $tc  = $self->{last_tc} // 0 ;
my $sc  = scalar keys %{$self->{local_selected}} ;
my $status ;

if (ref $self->{status_format} eq 'CODE')
	{
	$status = $self->{status_format}->($mc, $tc, $sc) ;
	}
elsif (defined $self->{status_format})
	{
	$status = sprintf($self->{status_format}, $mc, $tc, $sc) ;
	}
else
	{
	$status = msg(MSG_MATCH_COUNT, $mc, $tc) ;
	$status .= "  [$sc selected]" if $self->{multi} ;
	}

$self->{status_label}->set_text($status) ;
}

# ------------------------------------------------------------------------------

sub _update_list
{
my ($self, $state) = @_ ;

my $matches  = $state->{matches} // [] ;
my $store    = $self->{list_store} ;
my $query    = $self->{entry}->get_text() ;
my %selected = %{$self->{local_selected}} ;
my $pos      = $self->{local_pos} ;
my $stripe   = $self->{row_striping} ;

my $mc = $state->{matchCount} // $state->{match_count} // 0 ;
my $tc = $state->{totalCount} // $state->{total_count} // 0 ;
my $sc = scalar keys %selected ;

my $new_indices = join(',', map { $_->{index} // 0 } @$matches) ;
my $matches_changed = !defined $self->{last_match_indices}
	|| $new_indices ne $self->{last_match_indices}
	|| (($self->{last_query} // '') ne $query) ;

if ($matches_changed)
	{
	$store->clear() ;

	my $row = 0 ;

	for my $match (@$matches)
		{
		my $text      = $match->{text} // '' ;
		my $is_cursor = ($row == $pos) ? 1 : 0 ;
		my $stripe_bg = ($stripe && !$is_cursor)
			? $stripe->[$row % scalar @$stripe]
			: undef ;

		# Display text after transform_fn — positions must match what is shown
		my $display = $self->{transform_fn}
			? ($self->{transform_fn}->($text) // $text)
			: $text ;

		# For ANSI mode, use original item text (fzf strips ANSI from its response)
		my $idx      = $match->{index} // 0 ;
		my $ansi_src = ($self->{ansi} && defined $self->{_items_by_index})
			? ($self->{_items_by_index}{$idx} // $text)
			: $text ;

		my $markup = $self->_make_markup(
			$display,
			$self->_get_positions($display, $query),
			$is_cursor,
			$stripe_bg,
			$ansi_src,
			) ;
		my $iter = $store->append() ;
		$store->set($iter, 0, $markup, 1, $idx, 2, ($selected{$idx} ? 1 : 0), 3, $text) ;

		if ($self->{has_images} && defined $match->{_pixbuf})
			{
			$store->set($iter, 4, $match->{_pixbuf}) ;
			}

		$row++ ;
		}

	$self->{last_match_indices} = $new_indices ;
	$self->{last_query}         = $query ;
	$self->{last_pos}           = $pos ;
	}

$self->{last_mc} = $mc ;
$self->{last_tc} = $tc ;

$self->_update_status_label() ;
}

# ------------------------------------------------------------------------------

sub _maybe_fire_selection_change
{
my ($self, $old_sel, $changed_idx, $new_state, $changed_text) = @_ ;

return unless $self->{on_selection_change} ;

my %new_sel = %{$self->{local_selected}} ;
my $changed = (keys %new_sel != keys %$old_sel) ;

unless ($changed)
	{
	for my $k (keys %new_sel)
		{
		$changed = 1, last unless $old_sel->{$k} ;
		}
	}

return unless $changed ;

my @sel = map { [$_->{text}, $_->{index} // 0] }
	grep { $self->{local_selected}{ $_->{index} // 0 } }
	@{$self->{cached_matches}} ;

# Callback receives:
#   $widget, $selections, $changed_idx, $selected_state, $changed_text
# $changed_idx    — original index of the item that was toggled
# $selected_state — 1 if item was just selected, 0 if deselected
# $changed_text   — text of the toggled item
$self->{on_selection_change}->(
	$self,
	\@sel,
	$changed_idx // undef,
	$new_state   // undef,
	$changed_text // undef,
	) ;
}

# ------------------------------------------------------------------------------

sub _get_positions
{
my ($self, $text, $query) = @_ ;

return [] unless length($query) ;

# Use user-supplied position function if provided
return $self->{position_fn}->($text, $query) if $self->{position_fn} ;

return _fuzzy_positions($text, $query) ;
}

# ------------------------------------------------------------------------------

sub _fuzzy_positions
{
my ($text, $query) = @_ ;

# Find the leftmost subsequence match of query characters in text.
# Each query character must appear in order in text (case-insensitive).
# Returns arrayref of matching character indices in text, or [] if no match.
#
# fzf does not return match positions in its HTTP response.
# This implementation mirrors fzf's basic fuzzy matching logic.
# Issue filed: https://github.com/junegunn/fzf/issues/XXXX

my $lc_text  = lc($text) ;
my $lc_query = lc($query) ;
my @positions ;
my $ti = 0 ;

for my $qi (0 .. length($lc_query) - 1)
	{
	my $qc  = substr($lc_query, $qi, 1) ;
	my $idx = index($lc_text, $qc, $ti) ;

	return [] if $idx < 0 ;

	push @positions, $idx ;
	$ti = $idx + 1 ;
	}

return \@positions ;
}

# ------------------------------------------------------------------------------

my %ANSI_FG =
	(
	30 => '#000000', 31 => '#cc0000', 32 => '#4e9a06', 33 => '#c4a000',
	34 => '#3465a4', 35 => '#75507b', 36 => '#06989a', 37 => '#d3d7cf',
	90 => '#555753', 91 => '#ef2929', 92 => '#8ae234', 93 => '#fce94f',
	94 => '#729fcf', 95 => '#ad7fa8', 96 => '#34e2e2', 97 => '#eeeeec',
	) ;

my %ANSI_BG =
	(
	40 => '#000000', 41 => '#cc0000', 42 => '#4e9a06', 43 => '#c4a000',
	44 => '#3465a4', 45 => '#75507b', 46 => '#06989a', 47 => '#d3d7cf',
	100 => '#555753', 101 => '#ef2929', 102 => '#8ae234', 103 => '#fce94f',
	104 => '#729fcf', 105 => '#ad7fa8', 106 => '#34e2e2', 107 => '#eeeeec',
	) ;

sub _ansi_to_markup
{
my ($self, $text) = @_ ;

my $markup = '' ;
my $cur_fg = undef ;
my $cur_bg = undef ;
my $bold   = 0 ;
my $pos    = 0 ;
my $len    = length($text) ;

while ($pos < $len)
	{
	if (substr($text, $pos, 1) eq "\x1b"
		&& $pos + 1 < $len
		&& substr($text, $pos + 1, 1) eq '[')
		{
		my $end = index($text, 'm', $pos + 2) ;
		last if $end == -1 ;

		my $codes_str = substr($text, $pos + 2, $end - $pos - 2) ;
		$pos          = $end + 1 ;

		for my $code (split(/;/, $codes_str || '0'))
			{
			$code += 0 ;
			if    ($code == 0)             { $cur_fg = undef ; $cur_bg = undef ; $bold = 0 }
			elsif ($code == 1)             { $bold = 1 }
			elsif ($code == 22)            { $bold = 0 }
			elsif (exists $ANSI_FG{$code}) { $cur_fg = $ANSI_FG{$code} }
			elsif (exists $ANSI_BG{$code}) { $cur_bg = $ANSI_BG{$code} }
			}
		}
	else
		{
		my $ch = _escape_markup(substr($text, $pos, 1)) ;
		$pos++ ;

		if ($cur_fg || $cur_bg || $bold)
			{
			my $span = '<span' ;
			$span   .= " foreground=\"$cur_fg\""  if $cur_fg ;
			$span   .= " background=\"$cur_bg\""  if $cur_bg ;
			$span   .= ' weight="bold"'            if $bold ;
			$span   .= ">$ch</span>" ;
			$markup .= $span ;
			}
		else
			{
			$markup .= $ch ;
			}
		}
	}

return $markup ;
}

# ------------------------------------------------------------------------------

sub _make_markup
{
my ($self, $text, $positions, $is_cursor, $stripe_bg) = @_ ;

my $c   = $self->{colors} ;
my $cbg = $c->{cursor_bg} // '#2d6db5' ;
my $cfg = $c->{cursor_fg} // '#ffffff' ;

# Note: transform_fn is applied by the caller before calling _make_markup.
# Do NOT apply it again here.

if ($self->{ansi})
	{
	my $markup = $self->_ansi_to_markup($text) ;
	$markup = "<span background=\"$cbg\" foreground=\"$cfg\">$markup</span>" if $is_cursor ;
	return $markup ;
	}

# Tab expansion with position remapping
my $tw       = $self->{tab_width} // 8 ;
my $col      = 0 ;
my $expanded = '' ;
my %pos_map ;

for my $i (0 .. length($text) - 1)
	{
	$pos_map{$i} = length($expanded) ;
	my $ch = substr($text, $i, 1) ;

	if ($ch eq "\t")
		{
		my $spaces = $tw - ($col % $tw) ;
		$expanded .= ' ' x $spaces ;
		$col      += $spaces ;
		}
	else
		{
		$expanded .= $ch ;
		$col++ ;
		}
	}

$text = $expanded ;

my @mapped_pos = map { $pos_map{$_} // () } @{$positions // []} ;
my $escaped    = _escape_markup($text) ;
my $wfg        = $c->{widget_fg} ;
my $fg         = $c->{match_fg} ;
my $bg         = $c->{match_bg} ;

my $markup ;

if (!$self->{highlight} || !@mapped_pos)
	{
	$markup = $wfg ? "<span foreground=\"$wfg\">$escaped</span>" : $escaped ;
	}
else
	{
	my %pos = map { $_ => 1 } @mapped_pos ;
	$markup  = '' ;

	for my $i (0 .. length($text) - 1)
		{
		my $char = _escape_markup(substr($text, $i, 1)) ;

		if ($pos{$i})
			{
			my $span  = "<span foreground=\"$fg\"" ;
			$span    .= " background=\"$bg\"" if $bg ;
			$span    .= ">$char</span>" ;
			$markup  .= $span ;
			}
		elsif ($wfg)
			{
			$markup .= "<span foreground=\"$wfg\">$char</span>" ;
			}
		else
			{
			$markup .= $char ;
			}
		}
	}

if ($is_cursor)
	{
	$markup = "<span background=\"$cbg\" foreground=\"$cfg\">$markup</span>" ;
	}
elsif ($stripe_bg)
	{
	$markup = "<span background=\"$stripe_bg\">$markup</span>" ;
	}

return $markup ;
}

# ------------------------------------------------------------------------------

sub _escape_markup
{
my ($text) = @_ ;
$text =~ s/&/&amp;/g ;
$text =~ s/</&lt;/g ;
$text =~ s/>/&gt;/g ;
return $text ;
}

# ------------------------------------------------------------------------------

sub _cleanup
{
my ($self) = @_ ;

$self->_stop_bg_poll() ;

if ($self->{debounce_timer})
	{
	Glib::Source->remove($self->{debounce_timer}) ;
	$self->{debounce_timer} = undef ;
	}

$self->{process}->stop() if $self->{process} ;
$self->{process} = undef ;
}

# ------------------------------------------------------------------------------
# Public methods

sub set_items
{
my ($self, $items, $query) = @_ ;

$self->{list_store}->clear() ;
$self->_set_loading(1) ;
$self->_stop_bg_poll() ;
$self->{query_buffer}       = undef ;
$self->{last_mc}            = undef ;
$self->{last_tc}            = undef ;
$self->{last_pos}           = -1 ;
$self->{last_match_indices} = undef ;
$self->{last_query}         = undef ;
$self->{cached_matches}     = [] ;
$self->{local_pos}          = 0 ;
$self->{local_selected}     = {} ;

my $effective_query = defined $query ? $query : $self->{entry}->get_text() ;
$self->{entry}->set_text($effective_query) if defined $query ;

unless ($self->{process})
	{
	$self->_start_fzf($items) ;
	return ;
	}

$self->{process}->{items}    = $items ;
$self->{process}->{on_ready} = sub { $self->_on_process_ready() } ;
$self->{process}->set_items($items, $effective_query) ;
}

# ------------------------------------------------------------------------------

sub reload_items
{
my ($self, $items) = @_ ;

$items //= $self->{process}{items} ;
$self->set_items($items, $self->{entry}->get_text()) ;
}

# ------------------------------------------------------------------------------

sub set_query
{
my ($self, $text) = @_ ;

$self->{entry}->set_text($text // '') ;
}

# ------------------------------------------------------------------------------

sub freeze
{
my ($self) = @_ ;

$self->{frozen} = 1 ;
$self->_stop_bg_poll() ;
}

# ------------------------------------------------------------------------------

sub unfreeze
{
my ($self) = @_ ;

$self->{frozen} = 0 ;
$self->_refresh() ;
$self->_start_bg_poll() ;
}

# ------------------------------------------------------------------------------

sub set_poll_interval
{
my ($self, $ms) = @_ ;

$self->{poll_ms} = $ms ;
$self->_start_bg_poll() if $self->{bg_poll_timer} ;
}

# ------------------------------------------------------------------------------

sub get_match_count  { $_[0]->{last_mc} // 0 }
sub get_total_count  { $_[0]->{last_tc} // 0 }
sub get_query        { $_[0]->{entry}->get_text() }
sub query_widget     { $_[0]->{entry} }
sub list_widget      { $_[0]->{scroll_win} }
sub status_widget    { $_[0]->{status_label} }
sub header_widget    { $_[0]->{header_label} }
sub info_widget      { $_[0]->{info_label} }

sub set_placeholder_text { $_[0]->{entry}->set_placeholder_text($_[1]) }

# ------------------------------------------------------------------------------

sub get_selection
{
my ($self) = @_ ;

return [] unless @{$self->{cached_matches}} ;

if ($self->{multi} && %{$self->{local_selected}})
	{
	return [map { [$_->{text}, $_->{index} // 0] }
		grep { $self->{local_selected}{ $_->{index} // 0 } }
		@{$self->{cached_matches}}] ;
	}

my $match = $self->{cached_matches}[$self->{local_pos}] ;
return [] unless $match ;
return [[$match->{text}, $match->{index} // 0]] ;
}

# ------------------------------------------------------------------------------

sub get_filtered_list
{
my ($self) = @_ ;

return [map { [$_->{text}, $_->{index} // 0] } @{$self->{cached_matches}}] ;
}

1 ;
