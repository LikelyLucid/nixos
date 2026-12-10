The loop was rendered from the MIT-licensed living-ascii sample at upstream
commit `510bd644e88d37a40a0143e8c926ad989f60da32`.

https://github.com/yusen-dev/living-ascii

The render used `mode=ascii&export=ascii&width=960&height=540&fps=15`.
It was encoded with H.264 and integer nearest-neighbor scaling to 1920×1080.
The checked-in Wallust outputs and RuneBar overrides are from the accepted
desktop trial.

On artsxps, the Hyprland Wallust startup script starts the user service.
To start again without logging in again, run
`systemctl --user start living-ascii-wallpaper.service`. Stop the service to
restore the previous wallpaper and palette for the current session.
