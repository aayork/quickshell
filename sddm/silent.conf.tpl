; SilentSDDM settings for this desktop. bin/greeter-sync fills in the colours
; and font and writes the result to /var/lib/aayork-greeter/silent.conf.

[General]
scale = 1.0
enable-animations = true
animated-background-placeholder = ""
background-fill-mode = "fill"

[LockScreen]
display = true
background = "aayork.jpg"
use-background-color = false
background-color = "{{background}}"
blur = 64
brightness = 0.0
saturation = 0.0

[LockScreen.Clock]
display = true
position = "center"
align = "center"
format = "h:mm AP"
font-family = "{{font}}"
font-size = 64
font-weight = 400
color = "{{bright_foreground}}"

[LockScreen.Date]
display = true
format = "dddd, MMMM d"
locale = "en_US"
font-family = "{{font}}"
font-size = 14
font-weight = 400
color = "{{foreground}}"
margin-top = 0

[LockScreen.Message]
display = true
position = "bottom-center"
align = "center"
text = "Press any key"
font-family = "{{font}}"
font-size = 12
font-weight = 400
display-icon = false
color = "{{dark_foreground}}"
paint-icon = true
spacing = 0

[LoginScreen]
background = "aayork.jpg"
use-background-color = false
background-color = "{{background}}"
blur = 64
brightness = 0.0
saturation = 0.0

[LoginScreen.LoginArea]
position = "center"
margin = -1

[LoginScreen.LoginArea.Avatar]
shape = "circle"
active-size = 96
inactive-size = 56
inactive-opacity = 0.55
active-border-size = 2
inactive-border-size = 1
active-border-color = "{{accent}}"
inactive-border-color = "{{muted}}"
always-active = false

[LoginScreen.LoginArea.Username]
font-family = "{{font}}"
font-size = 16
font-weight = 400
color = "{{bright_foreground}}"
margin = 10

[LoginScreen.LoginArea.PasswordInput]
width = 250
height = 34
display-icon = false
font-family = "{{font}}"
font-size = 12
icon = "password.svg"
icon-size = 14
content-color = "{{foreground}}"
background-color = "{{background}}"
background-opacity = 0.6
border-size = 1
border-color = "{{accent}}"
border-radius-left = 2
border-radius-right = 2
margin-top = 14
masked-character = "●"

[LoginScreen.LoginArea.LoginButton]
background-color = "{{background}}"
background-opacity = 0.6
active-background-color = "{{accent}}"
active-background-opacity = 1.0
icon = "arrow-right.svg"
icon-size = 16
content-color = "{{foreground}}"
active-content-color = "{{background}}"
border-size = 1
border-color = "{{accent}}"
border-radius-left = 2
border-radius-right = 2
margin-left = 6
show-text-if-no-password = true
hide-if-not-needed = true
font-family = "{{font}}"
font-size = 12
font-weight = 400

[LoginScreen.LoginArea.Spinner]
display-text = true
text = "Logging in"
font-family = "{{font}}"
font-weight = 400
font-size = 12
icon-size = 24
icon = "spinner.svg"
color = "{{foreground}}"
spacing = 6

[LoginScreen.LoginArea.WarningMessage]
font-family = "{{font}}"
font-size = 11
font-weight = 400
normal-color = "{{foreground}}"
warning-color = "{{yellow}}"
error-color = "{{red}}"
margin-top = 10

[LoginScreen.MenuArea.Buttons]
margin-top = 24
margin-right = 24
margin-bottom = 24
margin-left = 24
size = 32
border-radius = 2
spacing = 6
font-family = "{{font}}"

[LoginScreen.MenuArea.Popups]
max-height = 300
item-height = 28
item-spacing = 2
padding = 6
display-scrollbar = true
margin = 6
background-color = "{{background}}"
background-opacity = 0.92
active-option-background-color = "{{selection}}"
active-option-background-opacity = 1.0
content-color = "{{foreground}}"
active-content-color = "{{bright_foreground}}"
font-family = "{{font}}"
border-size = 1
border-color = "{{muted}}"
font-size = 11
icon-size = 14

[LoginScreen.MenuArea.Session]
display = true
position = "bottom-left"
index = 0
popup-direction = "up"
popup-align = "start"
display-session-name = true
button-width = 220
popup-width = 220
background-color = "{{foreground}}"
background-opacity = 0.0
active-background-opacity = 0.08
content-color = "{{foreground}}"
active-content-color = "{{bright_foreground}}"
border-size = 0
font-size = 11
icon-size = 16

[LoginScreen.MenuArea.Layout]
display = false

[LoginScreen.MenuArea.Keyboard]
display = false

[LoginScreen.MenuArea.Power]
display = true
position = "bottom-right"
index = 0
popup-direction = "up"
popup-align = "end"
popup-width = 120
background-color = "{{foreground}}"
background-opacity = 0.0
active-background-opacity = 0.08
content-color = "{{foreground}}"
active-content-color = "{{bright_foreground}}"
border-size = 0
icon = "power.svg"
icon-size = 16

[LoginScreen.VirtualKeyboard]
start-hidden = true
background-color = "{{background}}"
background-opacity = 0.92
key-content-color = "{{foreground}}"
key-color = "{{lighter_background}}"
key-opacity = 1.0
key-active-background-color = "{{accent}}"
key-active-opacity = 1.0
selection-background-color = "{{selection}}"
selection-content-color = "{{bright_foreground}}"
primary-color = "{{background}}"

[Tooltips]
enable = true
font-family = "{{font}}"
font-size = 11
content-color = "{{foreground}}"
background-color = "{{background}}"
background-opacity = 0.92
border-radius = 2
