//// Animator -- an application for program-generated drawings.

import builtins
import data
import drawing
import editor
import errors
import examples
import gleam/float
import gleam/int
import gleam/list
import gleam/result
import gleam/string
import lustre
import lustre/attribute as attr
import lustre/effect.{type Effect}
import lustre/element.{type Element}
import lustre/element/html
import lustre/element/keyed
import lustre/event
import parser
import render
import shape.{type Path}


/// Your app's public address, once you've deployed it in Problem 13, such as
/// "https://your-username.github.io/animator/".
pub const public_url = ""

/// Set to True if you would like your app's URL included in the course gallery.
pub const include_app_in_gallery = False

/// A link to your video from Problem 14, which anyone with the link can watch.
pub const video_url = ""

/// Set to True if you would like your video included in the course gallery.
pub const include_video_in_gallery = False

const default_code =
  "fn draw(shape_slider: Int) -> List(Path) {\n  let size = shape_slider * 10\n  [Path(Line(Point(0, 0), Point(size, size)), 0, 10, 2)]\n}\n"

// Stroke colour passed to render_path. The canvas background is near-black.
const stroke_color = "#e8d8b0"

const minimum_snowflake_edges = 5
const maximum_snowflake_edges = 15

// ── Model ──────────────────────────────────────────────────────────────────────

pub type Model {
  Model(
    source: String,
    library: data.Library,
    picker_version: Int,
    code_open: Bool,
    shape_slider: Int,
    snowflake_edges: Int,
    cuts_per_edge: Int,
    speed: Float,
    output: String,
  )
}

pub type Msg {
  SetCode(String)
  SetShape(String)
  SetSnowflakeEdges(String)
  SetCuts(String)
  SetSpeed(String)
  ChooseDrawing(String)
  CreateDrawing(String)
  ToggleCode
}

// ── Init ───────────────────────────────────────────────────────────────────────

pub fn init(_flags: Nil) -> #(Model, Effect(Msg)) {
  let library = data.load_library()
  let source = data.load_source(library.active)
  let model =
    Model(
      source:,
      library:,
      picker_version: 0,
      code_open: True,
      shape_slider: 10,
      snowflake_edges: 6,
      cuts_per_edge: builtins.default_cuts_per_edge,
      speed: 1.0,
      output: "",
    )

  show_drawing(model)
}

// Parse and evaluate a draw function with the current drawing controls.
// Return the rendered paths or a human-readable error message.
fn run_source(model: Model) -> Result(List(Path), String) {
  // Snowflake examples use 5 + shape_slider / 10 to get the edge count.
  let shape_slider = case model.library.active == examples.snowflake_name {
    True -> { model.snowflake_edges - minimum_snowflake_edges } * 10
    False -> model.shape_slider
  }
  let global = builtins.global_frame_with_cuts(model.cuts_per_edge)
  case parser.parse_program(model.source, global) {
    Error(msg) -> Error(msg)
    Ok(program) ->
      drawing.try_draw(shape_slider, program)
      // Convert Error(EvalError) to Error(String) with a useful error message.
      |> result.map_error(errors.error_message)
  }
}

// ── Update ─────────────────────────────────────────────────────────────────────

pub fn update(model: Model, msg: Msg) -> #(Model, Effect(Msg)) {
  case msg {
    ToggleCode -> #(Model(..model, code_open: !model.code_open), effect.none())
    SetCode(text) -> {
      let #(next, drawing_effect) = redraw(Model(..model, source: text), True)
      #(
        next,
        effect.batch([
          effect.from(fn(_) { data.save_source(model.library.active, text) }),
          drawing_effect,
        ]),
      )
    }

    ChooseDrawing("") -> #(
      model,
      effect.from(fn(dispatch) {
        dispatch(CreateDrawing(string.trim(data.prompt_drawing_name())))
      }),
    )

    ChooseDrawing(name) -> open_drawing(model, name, data.load_source(name))

    CreateDrawing(name) ->
      case name == "" || name == model.library.active {
        True -> #(
          Model(..model, picker_version: model.picker_version + 1),
          effect.none(),
        )
        False ->
          case list.contains(model.library.names, name) {
            True -> open_drawing(model, name, data.load_source(name))
            False -> open_drawing(model, name, default_code)
          }
      }   
    // SetCode(text) -> redraw(Model(..model, source: text), True)

    SetShape(value) ->
      case int.parse(value) {
        Ok(shape_slider) ->
          redraw(Model(..model, shape_slider: shape_slider), False)
        Error(_) -> #(model, effect.none())
      }

    SetSnowflakeEdges(value) ->
      case int.parse(value) {
        Ok(edges)
          if edges >= minimum_snowflake_edges && edges <= maximum_snowflake_edges
        -> redraw(Model(..model, snowflake_edges: edges), False)
        _ -> #(model, effect.none())
      }

    SetCuts(value) ->
      case int.parse(value) {
        Ok(cuts) if cuts >= 1 && cuts <= 5 ->
          redraw(Model(..model, cuts_per_edge: cuts), False)
        _ -> #(model, effect.none())
      }

    SetSpeed(value) ->
      case result.lazy_or(float.parse(value), fn() {
        int.parse(value) |> result.map(int.to_float)
      }) {
        Ok(speed) -> #(
          Model(..model, speed: speed),
          effect.from(fn(_) { render.set_speed(speed) }),
        )
        Error(_) -> #(model, effect.none())
      }
  }
}

fn open_drawing(
  model: Model,
  name: String,
  source: String,
) -> #(Model, Effect(Msg)) {
  let names = case list.contains(model.library.names, name) {
    True -> model.library.names
    False -> list.append(model.library.names, [name])
  }
  let library = data.Library(active: name, names:)
  let #(next, opening) =
    show_drawing(Model(..model, library:, source:, code_open: True))

  #(
    next,
    effect.batch([
      effect.from(fn(_) {
        data.save_source(name, source)
        data.save_library(library)
      }),
      opening,
    ]),
  )
}

fn show_drawing(model: Model) -> #(Model, Effect(Msg)) {
  let #(next, drawing_effect) = redraw(model, True)
  let drawing_effect = case next.output {
    "" -> drawing_effect
    _ -> effect.from(fn(_) { render.set_drawing([]) })
  }

  #(next, effect.batch([editor.mount(model.source, SetCode), drawing_effect]))
}

fn redraw(model: Model, restart: Bool) -> #(Model, Effect(Msg)) {
  case run_source(model) {
    Ok(paths) -> {
      let rendered =
        list.map(paths, fn(path) { render.render_path(path, stroke_color) })

      #(
        Model(..model, output: ""),
        effect.from(fn(_) {
          render.set_drawing(rendered)
          case restart {
            True -> render.reset_clock()
            False -> Nil
          }
        }),
      )
    }
    Error(msg) -> #(Model(..model, output: msg), effect.none())
  }
}
// ── View ──────────────────────────────────────────────────────────────────
//
// Two side-by-side panes: the code editor on the left and its rendered output on
// the right. The code column can be hidden to expand the right pane.

pub fn view(model: Model) -> Element(Msg) {
  let app_class = case model.code_open {
    True -> "app"
    False -> "app code-hidden"
  }
  // The code column still exists even when hidden (CSS collapses it) so the
  // mounted CodeMirror editor keeps its state across show/hide.
  html.div([attr.class(app_class)], [
    html.div([attr.class("code-col")], [
      editor.view_panel(ToggleCode),
    ]),
    view_anim(model),
  ])
}

fn view_anim(model: Model) -> Element(Msg) {
  html.div([attr.class("canvas-area")], [
    view_reveal_code(model),
    html.canvas([
      attr.id("animation-canvas"),
      attr.class("canvas"),
    ]),
    view_output(model),    view_sliders(model),
  ])
}
fn view_drawing_select(model: Model) -> Element(Msg) {
  let options = list.map(model.library.names, fn(name) {
    html.option(
      [attr.value(name), attr.selected(name == model.library.active)],
      name,
    )
  })

  let select =
    html.select(
      [
        attr.attribute("data-test-id", "drawing-select"),
        attr.attribute("aria-label", "Drawing"),
        event.on_change(ChooseDrawing),
      ],
      list.append(options, [html.option([attr.value("")], "New drawing…")]),
    )

  // Recreate the select after cancellation so it shows the current drawing.
  keyed.div([], [#(int.to_string(model.picker_version), select)])
}

fn view_sliders(model: Model) -> Element(Msg) {
  let snowflake = model.library.active == examples.snowflake_name
  html.div([attr.class("animation-controls")], [
    view_drawing_select(model),
    case snowflake {
      True ->
        view_count_slider(
          "Edges",
          "edges-slider",
          model.snowflake_edges,
          minimum_snowflake_edges,
          maximum_snowflake_edges,
          SetSnowflakeEdges,
        )
      False -> view_shape_slider(model.shape_slider)
    },
    case snowflake {
      True ->
        view_count_slider(
          "Cuts per edge", "cuts-slider", model.cuts_per_edge, 1, 5, SetCuts,
        )
      False -> element.none()
    },
    html.label([], [
      html.text("Speed"),
      html.input([
        attr.type_("range"),
        attr.attribute("data-test-id", "speed-slider"),
        attr.min("-3"),
        attr.max("3"),
        attr.step("0.1"),
        attr.value(float.to_string(model.speed)),
        event.on_input(SetSpeed),
      ]),
    ]),
  ])
}

fn view_shape_slider(shape: Int) -> Element(Msg) {
  html.label([], [
    html.text("Shape"),
    html.input([
      attr.type_("range"),
      attr.attribute("data-test-id", "shape-slider"),
      attr.min("0"),
      attr.max("100"),
      attr.step("1"),
      attr.value(int.to_string(shape)),
      event.on_input(SetShape),
    ]),
  ])
}

fn view_count_slider(
  label: String,
  test_id: String,
  count: Int,
  min: Int,
  max: Int,
  on_input: fn(String) -> Msg,
) -> Element(Msg) {
  let value = int.to_string(count)
  html.label([], [
    html.span([], [html.text(label)]),
    html.input([
      attr.type_("range"),
      attr.attribute("data-test-id", test_id),
      attr.attribute("aria-label", label),
      attr.min(int.to_string(min)),
      attr.max(int.to_string(max)),
      attr.step("1"),
      attr.value(value),
      event.on_input(on_input),
    ]),
    html.span([attr.attribute("aria-hidden", "true")], [html.text(value)]),
  ])
}

// Errors stay as text. A successful drawing is shown by the canvas, so the
// inspected path list is not printed.
fn view_output(model: Model) -> Element(Msg) {
  case model.output {
    "" -> element.none()
    text -> html.pre([attr.class("output")], [html.text(text)])
  }
}

// The button that brings the code column back, overlaid on the top-left of the
// right pane. Nothing is rendered while the column is already showing (its own
// header holds the button that hides it).
fn view_reveal_code(model: Model) -> Element(Msg) {
  case model.code_open {
    True -> element.none()
    False ->
      html.button(
        [
          attr.class("icon-btn reveal-code"),
          attr.attribute("title", "Show code"),
          event.on_click(ToggleCode),
        ],
        [html.text("⟩")],
      )
  }
}

// ── Main ───────────────────────────────────────────────────────────────────────

pub fn main() -> Nil {
  let app = lustre.application(init, update, view)
  let assert Ok(_) = lustre.start(app, "#app", Nil)
  Nil
}
