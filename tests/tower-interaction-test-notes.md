# Tower interaction regression test

The tower interaction test now instantiates the main PackedScene and adds it to the SceneTree before invoking the production upgrade and sale methods. This mirrors the runtime node lifecycle and ensures CanvasItem redraw requests are exercised in a valid scene context.