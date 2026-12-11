rex.bind("alt+cmd+l", "pane.focus", { direction = "right" })
rex.bind("alt+cmd+j", "pane.focus", { direction = "down" })
rex.bind("alt+cmd+h", "pane.focus", { direction = "left" })
rex.bind("alt+cmd+k", "pane.focus", { direction = "up" })

rex.bind("alt+cmd+[", "pane.focus_previous")
rex.bind("alt+cmd+]", "pane.focus_next")

rex.mode("resize", { exclusive = true })
rex.bind("cmd+r", "client.mode.enter", { name = "resize" })

rex.bind("resize/h", "pane.resize", { direction = "left" })
rex.bind("resize/l", "pane.resize", { direction = "right" })
rex.bind("resize/j", "pane.resize", { direction = "up" })
rex.bind("resize/k", "pane.resize", { direction = "down" })

-- Hold shift for bigger steps
rex.bind("resize/shift+h", "pane.resize", {
  direction = "left",
  amount = 15,
})
rex.bind("resize/shift+l", "pane.resize", {
  direction = "right",
  amount = 15,
})

rex.bind("resize/=", "pane.balance")
rex.bind("resize/enter", "client.mode.exit")
