# marrow

**Finds an actor by its name on any machine, and starts it again elsewhere when its machine dies.** Much like Horde for Elixir, and on top of [cells](https://github.com/Maplesoup/blood-cells).

## What it is for

Several machines run the same program, and one of them has the chat room `room/42`. Which one? And what if that machine has just died? With marrow nobody has to know: ask for `room/42`, and you get it. If there is
none it is started, and if its machine is lost another one takes over within seconds.

- **One way to do it.** The same call finds an actor or starts it.
- **No leader and no database.** All machines know all names, so finding one takes no message to another machine.
- **Strict if you want it.** It can promise that there is never a second one with the same name, at the price of a few seconds' pause when machines are lost.

Use it for rooms, games, devices, sessions: whatever others look for by name. **Everything is in memory**, so an actor that starts again elsewhere begins afresh. What must not be lost goes into [helix](https://github.com/Maplesoup/blood-helix).

It needs a Blood with a few additions: see [getting started](#getting-started). A prototype, for Linux on x86-64.

## Getting started

It needs a Blood with a few additions, which is in [Maplesoup/blood](https://github.com/Maplesoup/blood/tree/actors-proto), on the branch `actors-proto`. To build that takes about ten minutes, and 16 GB of memory with some swap, on Linux with
Clang 23: the steps are in [the workflow that does it](https://github.com/Maplesoup/blood/blob/actors-proto/.github/workflows/proto-compiler.yml). Put the `blood` that comes out of it in your path.

```sh
git clone https://github.com/Maplesoup/blood-marrow && cd blood-marrow
sh setup.sh                    # fetches what it is built with into this folder
blood test pkg/marrow
```

These try it for real, as whole programs:

```sh
sh apps/marrow/check.sh
```

Your own program goes into a folder under `apps`. It is listed in `workspace.blood`, and has `Dep { name: "marrow", .. }` in its `package.blood`.

## Getting one by its name

    // In an actor. `Rooms` is a service with `fn start(_me: cells.Id<Room>, move name: str) -> Room`.
    marrow.start(mut ctx, "room/42", Rooms.msg_start("42"), Hall.then_opened())

    fn opened(mut s: Lobby, reply: cells.Reply<cells.Id<Room>>, mut ctx: cells.Context<Lobby>) {
        if reply is .Got(room) { ctx.send(room, Rooms.msg_enter(ctx.me)) }
    }

Outside of actors it is `marrow.start_from(pool, "room/42", Rooms.msg_start("42"))`, which waits and answers the `Reply`.

Every machine of the program runs this beside its actors, and lists `Names` among its kinds:

    @derive(cells.Kinds) pub enum All { Rooms(Rooms.Msg), Halls(Hall.Msg), Names(marrow.Names.Msg) }

    cells.system<All>(seat, 100_000u64, cells.Limits {}) { p => marrow.beside(p, marrow.Spec {}) }

## Which actors get a name

One that others have to find, or that has to go on when its machine dies. An actor that only whoever started it talks to needs none: `ctx.start`. Of a tree of actors only the one at the top
has a name, and its `start` makes the rest, on whichever machine that is.

- There is one way to find and to start: `marrow.start`. Whoever comes first starts it, and all others get the same one. What they say it is to start with is not looked at then.
- `Down` and `TooLate` mean that nobody can tell now. It can be asked again without harm. `Down` also comes if the name belongs to an actor of another kind: so begin names with what they are for, `room/42`, `user/42`.
- Which machine it starts on is worked out from the name, so names are spread over all machines.
- It is there until it is stopped, as with `ctx.stop(ctx.me)`. Then the name is free, and the next one who wants it starts a new one. So have an actor stop itself when nobody needs it any more.
- If it crashes it starts again where it is, as any actor does, and keeps its id.
- **If its machine dies it starts again on another one**, with what it was started with and nothing else, and has another id. Nobody has to ask for it. Whoever kept the old id hears `Down`, and asks for the name again.
- The name and what it starts with are copied to every machine. Keep that small: a number or a name, not a document.

What it has to remember beyond that is saved, as in [helix](https://github.com/Maplesoup/blood-helix), and read in its `start`.

## Only ever one

Machines can lose sight of each other while all of them run. Then each part takes the other for dead, and starts what it had. Once they meet again the older actor of each name stays and the other is stopped. For a
chat room that is right: people on both sides can go on. For what does harm if it runs twice, say how many machines there are to be:

    marrow.beside(p, marrow.Spec { most_of: 3 })        // the same on all machines

Then a name runs only where most of the three can be reached. A machine that can not reach them stops its named actors after 4 seconds, and the others wait for 6 before they start them, so there is never a second one.

- Two of three have to be there, or nothing with a name runs. With `most_of: 5` three of five have to be.
- This goes for all names of the program. When it begins it waits for 6 seconds.
- A machine that stands still, as a laptop that is closed or a virtual machine that is moved, does not notice. When it wakes its actors may handle what had come, for a moment, before they are stopped.
- One **at a time** is not once. A job that its machine died on begins again from the start on another one. What may not be done twice, such as a payment, needs a number of its own that whoever does it remembers.

## How it works

Each machine has one actor, `Names`, and they talk in ordinary messages. Each has a list of the names whose actors it runs, which only it changes, and tells the others of every change, and once a second that it is
there. So every machine knows all names, and to find one takes no message to another machine. A machine that is silent for 6 seconds, or has left, has lost its names. Every other machine works out by itself who is
to have each of them, and as all know the same, they agree. There is no leader.

Measured with three machines as processes on one computer with two cores: a name that is there takes 10 us to find and a new one 0.4 ms, with 1,000 names. When a machine was killed its names ran again after 2 seconds at
most, and with `most_of` after 7.

With `most_of` a machine first tells the others which name it takes, and starts the actor once most of them have granted it. They grant a name to one machine at a time.

- `desk.blood`: what a machine knows and decides. It has no clock and sends nothing, so that `sim_tests.blood` can play five machines through hours of trouble in seconds.
- `names.blood`: the actor, and `start`. `hands.blood`: what it has done outside of it.
- `apps/marrow`: a program to try it with. `sh apps/marrow/check.sh` kills machines, has another release take over, and freezes one.
