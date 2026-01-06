@@doc("Sample ReScript file for testing rescript-ts-mode")

// Type definitions
type user = {
  name: string,
  age: int,
  active?: bool,
}

type result<'a, 'e> =
  | Ok('a)
  | Error('e)


@unboxed
type status = @as("error") Error | @as("warning") Warning | @as("success") Success


@unboxed
type color = | ...status | String(string)


/** Comment that is is doc (a la jsdoc)
 *
 */
module type Identifier = {
  type t

  module Comparator: Belt.Id.Comparable with type t = t
  module Map: MapType with type key = t
  module Set: SetType with type key = t
  module MutableSet: MutableSetType with type key = t

  @deprecated
  module SortArray: SortArray with type element = t
}


@doc("Docstring attached to the module Utils")
module Utils = {
  let add = (a, b) => a + b

  let multiply: (int, int) => int = (a, b) => {
    a * b
  }
}

// Let bindings
let greeting = "Hello, World!"
let numbers = [1, 2, 3, 4, 5]
let tuple = (1, "two", true)

let regularExp = /[a-z]+[a-zA-Z_]*/

// Function with pattern matching
let describe = (user: user) => {
  switch user.active {
  | true => `${user.name} is active`
  | false => `${user.name} is inactive`
  }
}

// Async function
let fetchData = async () =>
    await Promise.resolve("data")


// JSX component
module Button = {
  @react.component
  let make = (~onClick, ~children) => {
    <button onClick={onClick}>
      {children}
    </button>
  }
}

// Exception handling
exception NotFound(string)

let findUser = (id: int) => {
  try {
    if id == 0 {
      raise(NotFound("User not found"))
    } else {
      Some({name: "John", age: 30, active: true})
    }
  } catch {
  | NotFound(msg) => {
      Js.log(msg)
      None
    }
  }
}

// Private block
%%private(
  // External binding
  @val external setTimeout: (unit => unit, int) => float = "setTimeout"
)

// Pipe operators
let result =
  numbers
  ->Belt.Array.map(x => x * 2)
  ->Belt.Array.keep(x => x > 4)

// Record update
let updatedUser = {
  ...{name: "Jane", age: 25, active: false},
  active: true,
}
