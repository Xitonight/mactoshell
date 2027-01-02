# Changelog

## [0.8.0](https://github.com/Xitonight/mactoshell/compare/v0.7.3...v0.8.0) (2026-12-31)


### Features

* **notifications:** add android-style message grouping ([e6cbc08](https://github.com/Xitonight/mactoshell/commit/e6cbc084238c014277b915aaf787a05a60b2e49d))
* **notifications:** add center keybinds and dnd animations ([baae9dc](https://github.com/Xitonight/mactoshell/commit/baae9dccbe67c2b34e3bc6b51ffbbeab0c5262d7))
* **notifications:** animate center height transitions ([bb56889](https://github.com/Xitonight/mactoshell/commit/bb56889c30b52982b24316a2755e02d9a1e834bd))

## [0.7.3](https://github.com/Xitonight/mactoshell/compare/v0.7.2...v0.7.3) (2026-12-30)


### Bug Fixes

* **lockscreen:** use curveRendering to avoid rugged/wobbly curves ([b257b09](https://github.com/Xitonight/mactoshell/commit/b257b09a8a06fdc4b214b7b2894a4622ecf4cdfc))

## [0.7.2](https://github.com/Xitonight/mactoshell/compare/v0.7.1...v0.7.2) (2026-12-29)


### Bug Fixes

* **lockscreen:** fix and drastically improve animations ([a3f75cb](https://github.com/Xitonight/mactoshell/commit/a3f75cb5e644d70ebe4b569bece446b4d3d45831))

## [0.7.1](https://github.com/Xitonight/mactoshell/compare/v0.7.0...v0.7.1) (2026-12-29)


### Bug Fixes

* **whichkey:** fix animation on leaf keybinds press ([dcfb621](https://github.com/Xitonight/mactoshell/commit/dcfb621d045d9f8e8c28c62918305cb865e46e43))
* **whichkey:** keep chord pressed until key release ([eae914b](https://github.com/Xitonight/mactoshell/commit/eae914b8409c7ac15f95773dadd013cdad18b975))
* **whichkey:** resolve ASCII keys from event.key instead of event.text ([ff14288](https://github.com/Xitonight/mactoshell/commit/ff142888506ba36cb5fb85eac64b2c479ed3a413))

## [0.7.0](https://github.com/Xitonight/mactoshell/compare/v0.6.1...v0.7.0) (2026-12-29)


### Features

* implement custom region selector (slurp alternative) ([bf31c4f](https://github.com/Xitonight/mactoshell/commit/bf31c4ffeb81a3de30374989dbc72a70e729adbd))


### Bug Fixes

* **region:** fix (and improve) animations when switching between modes ([cce8ef5](https://github.com/Xitonight/mactoshell/commit/cce8ef5dae0285039e0c7a514cf8a7b02bc17c0e))

## [0.6.1](https://github.com/Xitonight/mactoshell/compare/v0.6.0...v0.6.1) (2026-12-29)


### Bug Fixes

* **whichkey:** prevent submenu shortcuts from spawning activated ([6527332](https://github.com/Xitonight/mactoshell/commit/65273327efb50acd2cd19deb18478815c07d8e7f))

## [0.6.0](https://github.com/Xitonight/mactoshell/compare/v0.5.0...v0.6.0) (2026-12-29)


### Features

* implement which-key module ([88eaf8b](https://github.com/Xitonight/mactoshell/commit/88eaf8b38b8933f5c55a588071a9f608bb2a2d9d))

## [0.5.0](https://github.com/Xitonight/mactoshell/compare/v0.4.1...v0.5.0) (2026-12-29)


### Features

* **bar:** add battery indicator ([8c57e25](https://github.com/Xitonight/mactoshell/commit/8c57e2558ea7d63bd6086ccbb75da6519a9e4024))

## [0.4.1](https://github.com/Xitonight/mactoshell/compare/v0.4.0...v0.4.1) (2026-12-28)


### Performance Improvements

* **media:** use static state badge and 4s progress timer ([16e8541](https://github.com/Xitonight/mactoshell/commit/16e8541d32d4028b0c3c6dcd8db3983c4cc846bd))
* **network:** check for network status with nmcli monitor instead of polling ([73dd0f1](https://github.com/Xitonight/mactoshell/commit/73dd0f16bfb629e041ce217a7f22642a2d93adbf))
* **notifications:** centralize popup expiry timer in singleton ([9989286](https://github.com/Xitonight/mactoshell/commit/9989286b3d539d999a0f72f1c613c09f117528db))
* **time:** use seconds polling only when actually showing seconds ([0778dd7](https://github.com/Xitonight/mactoshell/commit/0778dd7c87e8125126ba156bd9b4f1dbd6a93b3e))
* **wallpaper:** release hidden wallpaper texture after fade-out ([8b9f4d2](https://github.com/Xitonight/mactoshell/commit/8b9f4d2efe3595f631de7a45a7c35c133f0a9453))

## [0.4.0](https://github.com/Xitonight/mactoshell/compare/v0.3.0...v0.4.0) (2026-12-28)


### Features

* **lockscreen:** add two-stage m3 lockscreen ([79a1c03](https://github.com/Xitonight/mactoshell/commit/79a1c031922354cd73af2ef6a44ef29c06439714))
* **lockscreen:** buffer the first character pressed immediately ([3513bdc](https://github.com/Xitonight/mactoshell/commit/3513bdc77dbe3c168c3d045e6d5e96a2e897421c))
* **lockscreen:** improve unlocking animation ([2e8e652](https://github.com/Xitonight/mactoshell/commit/2e8e652cac1de226a0a96a7e2b1dad14b48898d7))
* **wallpaper:** add native desktop wallpaper ([f38fb13](https://github.com/Xitonight/mactoshell/commit/f38fb13158567c237b7bd1e3e020daa13c58b383))

## [0.3.0](https://github.com/Xitonight/mactoshell/compare/v0.2.0...v0.3.0) (2026-12-27)


### Features

* **devenv:** add git hooks ([0a1cffa](https://github.com/Xitonight/mactoshell/commit/0a1cffa44dd14491012710101f780e469fb10f49))
* **workspaces:** use connected button group ([ae14585](https://github.com/Xitonight/mactoshell/commit/ae14585c618e55ca37e9ad8989402f634f377468))
