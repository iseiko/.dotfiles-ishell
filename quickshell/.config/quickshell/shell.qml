import Quickshell
import 'ConnectionsConf'
import 'ModulesConf'
import 'OSDConf'
import 'ScriptsConf'


// Main file, it only launches the other modules
ShellRoot {
  Drawers {} // The frame around the screen, the bar and every popup that comes out of it
  Lock {}    // The lockscreen (unchanged)
}
