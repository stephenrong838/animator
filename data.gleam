//// The library of saved drawings. A drawing is a name and the source of its draw
//// function.

// ── localStorage (data_ffi.mjs) ───────────────────────────────────────────────

import examples
import gleam/dynamic/decode
import gleam/json
import gleam/list
import gleam/result
/// The string stored in localStorage under key, or an Error if there isn't one.
@external(javascript, "./data_ffi.mjs", "storageGet")
pub fn storage_get(key: String) -> Result(String, Nil)

/// Store value in localStorage under key, replacing anything already there. If that
/// isn't possible, this logs the reason to the browser console.
@external(javascript, "./data_ffi.mjs", "storageSet")
pub fn storage_set(key: String, value: String) -> Nil

// ── The new-drawing prompt (data_ffi.mjs) ─────────────────────────────────────

/// Prompt the user to name a new drawing; "" (empty string) means they
/// cancelled or left it blank.
@external(javascript, "./data_ffi.mjs", "promptDrawingName")
pub fn prompt_drawing_name() -> String

pub type Library {
  Library(active: String, names: List(String))
}

const library_key = "animator:library"

pub fn load_library() -> Library {
  let names = list.map(examples.all, fn(example) { example.0 })
  let fallback = Library(active: result.unwrap(list.first(names), ""), names:)

  let decoder = {
    use active <- decode.field("active", decode.string)
    use names <- decode.field("names", decode.list(decode.string))
    decode.success(Library(active:, names:))
  }

  case storage_get(library_key) {
     Ok(stored) -> {
      let saved = result.unwrap(json.parse(stored, decoder), fallback)
      let new_examples =
        list.filter(names, fn(name) { !list.contains(saved.names, name) })
      Library(..saved, names: list.append(saved.names, new_examples))
    }
    Error(_) -> fallback
  }
}

pub fn save_library(library: Library) -> Nil {
  let stored =
    json.object([
      #("active", json.string(library.active)),
      #("names", json.array(library.names, json.string)),
    ])
    |> json.to_string

  storage_set(library_key, stored)
}

pub fn load_source(name: String) -> String {
  case storage_get("animator:source:" <> name) {
    Ok(source) -> examples.upgrade_saved_source(name, source)
    Error(_) -> result.unwrap(list.key_find(examples.all, name), "")
  }
}

pub fn save_source(name: String, source: String) -> Nil {
  storage_set("animator:source:" <> name, source)
}
