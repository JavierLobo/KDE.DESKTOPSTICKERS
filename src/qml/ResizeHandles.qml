import QtQuick

// Resize grips on every edge and corner of a frameless window. The compositor
// runs the whole gesture (startSystemResize), so the opposite side stays put --
// Wayland clients can't position their own windows to do that themselves.
Item {
    id: root
    property Window target: null
    readonly property int edge: 5
    readonly property int corner: 12
    // Smaller at the top, where the header's buttons (the close one above all)
    // sit 5px in from the edge.
    readonly property int topCorner: 5
    signal resizeStarted()

    component Handle: MouseArea {
        property int edges: 0
        onPressed: {
            root.resizeStarted()
            root.target.startSystemResize(edges)
        }
    }

    Handle { edges: Qt.TopEdge; cursorShape: Qt.SizeVerCursor; height: root.edge
             anchors { top: parent.top; left: parent.left; right: parent.right } }
    Handle { edges: Qt.BottomEdge; cursorShape: Qt.SizeVerCursor; height: root.edge
             anchors { bottom: parent.bottom; left: parent.left; right: parent.right } }
    Handle { edges: Qt.LeftEdge; cursorShape: Qt.SizeHorCursor; width: root.edge
             anchors { left: parent.left; top: parent.top; bottom: parent.bottom } }
    Handle { edges: Qt.RightEdge; cursorShape: Qt.SizeHorCursor; width: root.edge
             anchors { right: parent.right; top: parent.top; bottom: parent.bottom } }

    // Declared after the edges so they win where the two overlap.
    Handle { edges: Qt.TopEdge | Qt.LeftEdge; cursorShape: Qt.SizeFDiagCursor; width: root.topCorner; height: root.topCorner
             anchors { top: parent.top; left: parent.left } }
    Handle { edges: Qt.TopEdge | Qt.RightEdge; cursorShape: Qt.SizeBDiagCursor; width: root.topCorner; height: root.topCorner
             anchors { top: parent.top; right: parent.right } }
    Handle { edges: Qt.BottomEdge | Qt.LeftEdge; cursorShape: Qt.SizeBDiagCursor; width: root.corner; height: root.corner
             anchors { bottom: parent.bottom; left: parent.left } }
    Handle { edges: Qt.BottomEdge | Qt.RightEdge; cursorShape: Qt.SizeFDiagCursor; width: root.corner; height: root.corner
             anchors { bottom: parent.bottom; right: parent.right } }
}
