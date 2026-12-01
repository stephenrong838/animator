//// The drawings that a browser with no saved library starts with: each one's
//// name and source.

pub const all = [
  #(
    "fan",
    "fn draw(shape_slider: Int) -> List(Path) {
  fan(30, Point(-200, -200))
}

fn fan(n: Int, start: Point) -> List(Path) {
  case n > 0 {
    True -> [Path(Line(start, Point(n * 10, 200)), 0, 30, 3), ..fan(n - 1, start)]
    False -> []
  }
}
",
  ),
  #(
    "square_spiral",
    "fn draw(shape_slider: Int) -> List(Path) {
  let turns = 20 + shape_slider / 4
  spiral(Point(0, 0), Point(1, 0), 0, turns)
}

fn spiral(p: Point, d: Point, i: Int, n: Int) -> List(Path) {
  case i == n {
    True -> []
    False -> {
      let len = { i / 2 + 1 } * 24
      let q = Point(p.x + d.x * len, p.y + d.y * len)
      [
        Path(Line(p, q), i * 3, i * 3 + 3, 3),
        ..spiral(q, Point(0 - d.y, d.x), i + 1, n)
      ]
    }
  }
}
",
  ),
  #(
    "string_art",
    "fn draw(shape_slider: Int) -> List(Path) {
  let n = 8 + shape_slider / 10
  list.flatten([
    quadrant(1, 1, n, 0),
    quadrant(-1, 1, n, n + 1),
    quadrant(-1, -1, n, { n + 1 } * 2),
    quadrant(1, -1, n, { n + 1 } * 3),
  ])
}

fn quadrant(sx: Int, sy: Int, n: Int, base: Int) -> List(Path) {
  strings(0, sx, sy, n, base)
}

fn strings(i: Int, sx: Int, sy: Int, n: Int, base: Int) -> List(Path) {
  case i > n {
    True -> []
    False -> {
      let a = Point(sx * 420 * i / n, 0)
      let b = Point(0, sy * 420 * { n - i } / n)
      let t = { base + i } * 2
      [Path(Line(a, b), t, t + 8, 2), ..strings(i + 1, sx, sy, n, base)]
    }
  }
}
",
  ),
  #(
    "tree",
    "fn draw(shape_slider: Int) -> List(Path) {
  let depth = 4 + shape_slider / 20
  branch(Point(0, 420), Point(0, -220), 0, depth)
}

fn branch(p: Point, d: Point, level: Int, depth: Int) -> List(Path) {
  case level == depth {
    True -> []
    False -> {
      let q = Point(p.x + d.x, p.y + d.y)
      let left = Point({ d.x - d.y } / 2, { d.y + d.x } / 2)
      let right = Point({ d.x + d.y } / 2, { d.y - d.x } / 2)
      [
        Path(Line(p, q), level * 4, level * 4 + 4, depth - level),
        ..list.append(
          branch(q, left, level + 1, depth),
          branch(q, right, level + 1, depth),
        )
      ]
    }
  }
}
",
  ),
  #(snowflake_name, snowflake_source),
]

pub const snowflake_name = "Snowflake"

const snowflake_source =
  "fn draw(shape_slider: Int) -> List(Path) {
  let arms = 5 + shape_slider / 10
  snowflake(arms, 350, cuts_per_edge)
}

fn snowflake(arms: Int, radius: Int, cuts: Int) -> List(Path) {
  let paper = paper_snowflake(arms, radius, cuts)
  [Path(paper, 0, 66, 1)]
}

fn paper_snowflake(arms: Int, radius: Int, cuts: Int) -> FoldedPaper {
  // A notch at 30 is 30% of the way from the center to the tip.
  let notches = notch_positions(1, cuts)
  FoldedPaper(arms, radius, notches)
}

fn notch_positions(index: Int, cuts: Int) -> List(Int) {
  case index > cuts {
    True -> []
    False -> {
      // Space the notches evenly between 21% and 64% of the folded edge.
      let percent = 21 + 43 * index / { cuts + 1 }
      [percent, ..notch_positions(index + 1, cuts)]
    }
  }
}
"

const helper_snowflake =
  "fn draw(shape_slider: Int) -> List(Path) {
  let arms = 5 + shape_slider / 10
  snowflake(arms, 350, cuts_per_edge)
}

fn snowflake(arms: Int, radius: Int, cuts: Int) -> List(Path) {
  let paper = paper_snowflake(arms, radius, cuts)
  [Path(paper, 0, 66, 1)]
}
"

const simple_snowflake =
  "fn draw(shape_slider: Int) -> List(Path) {
  let arms = 5 + shape_slider / 10
  let radius = 350
  snowflake(arms, radius, cuts_per_edge)
}
"

const timed_snowflake =
  "fn draw(shape_slider: Int) -> List(Path) {
  // Shape sets the number of arms from 5 to 15.
  let arms = 5 + shape_slider / 10
  let paper_radius = 350
  let triangular_notches_per_edge = cuts_per_edge

  // Fold the sheet, cut notches into the stack, then unfold.
  // Each cut is mirrored across a crease and repeated around the center.
  let paper = snowflake(arms, paper_radius, triangular_notches_per_edge)

  // Animator measures time in tenths of a second. 66 gives 6.6 seconds at speed 1.
  let duration_tenths = 66
  list.map(paper, fn(path) {
    Path(path.shape, path.start, path.start + duration_tenths, path.thickness)
  })
}
"

const slider_snowflake =
  "// Watch the paper fold, get cut, and unfold into a snowflake.
// Shape changes the number of arms. Cuts per edge changes the triangular notches.
// snowflake(arms: 3–16, radius: 60–460, cuts_per_edge: 1–5)
fn draw(shape_slider: Int) -> List(Path) {
  let arms = 5 + shape_slider / 10
  snowflake(arms, 350, cuts_per_edge)
}
"

const original_snowflake =
  "// Edit arms directly or use the Shape slider (5–15 arms)."
  <> old_snowflake_tail

const folded_snowflake =
  "// Watch the paper fold, get cut, and unfold into a snowflake.
// The Shape slider changes the number of arms (5–15)." <> old_snowflake_tail

const old_snowflake_tail =
  "
// snowflake(arms: 3–16, radius: 60–460, branches: 1–5)
fn draw(shape_slider: Int) -> List(Path) {
  let arms = 5 + shape_slider / 10
  snowflake(arms, 350, 3)
}
"

/// Update saved copies of the stock example while preserving user edits.
pub fn upgrade_saved_source(name: String, source: String) -> String {
  case
    name == snowflake_name
    && {
      source == original_snowflake
      || source == folded_snowflake
      || source == slider_snowflake
      || source == timed_snowflake
      || source == simple_snowflake
      || source == helper_snowflake
    }
  {
    True -> snowflake_source
    False -> source
  }
}
