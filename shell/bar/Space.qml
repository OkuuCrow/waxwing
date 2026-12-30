// An empty gap. It's wider while you edit the bar, so you can grab it.
import QtQuick
import qs.parts
Item { implicitWidth: Shell.editingBar ? 60 : 16 }
