import QtQuick
Item {
    id: icon
    property string glyph: ""
    property color ink: "#29292d"
    implicitWidth: 24; implicitHeight: 24
    readonly property bool drawn: ["\ue7c1","\ue8a5","\ue8b7","\ue774","\ue9d2","\ue81e","\ue707","\ue80f","\ue721","\ue81c","\ue897"].indexOf(glyph)>=0
    Canvas {
        id: drawing
        anchors.fill: parent; visible: icon.drawn
        onPaint: {
            var c=getContext("2d");c.reset();c.scale(width/24,height/24);c.strokeStyle=icon.ink;c.lineWidth=1.45;c.lineJoin="round";c.lineCap="round"
            function line(points){c.beginPath();for(var i=0;i<points.length;i++)i?c.lineTo(points[i][0],points[i][1]):c.moveTo(points[i][0],points[i][1]);c.stroke()}
            if(icon.glyph==="\ue7c1"){
                line([[12,2.5],[21,7.5],[21,17],[12,22],[3,17],[3,7.5],[12,2.5]])
                line([[3,7.5],[12,12.5],[21,7.5]]);line([[12,12.5],[12,22]])
            }else if(icon.glyph==="\ue8a5"){
                c.strokeRect(4,3,16,18);line([[8,3],[8,21]]);line([[11,8],[17,8]]);line([[11,12],[17,12]]);line([[11,16],[15,16]])
            }else if(icon.glyph==="\ue8b7"){
                line([[3,19],[3,5],[9,5],[11,8],[21,8],[21,19],[3,19]])
                line([[7,15],[10,12],[13,15],[16,11],[19,15]])
            }else if(icon.glyph==="\ue774"){
                c.strokeRect(3,4,18,16);line([[4,17],[9,11],[13,15],[16,12],[20,17]])
                c.beginPath();c.arc(16,8,1.5,0,Math.PI*2);c.stroke()
            }else if(icon.glyph==="\ue9d2"){
                line([[3,3],[3,21],[22,21]]);line([[6,16],[11,10],[15,13],[21,5]])
            }else if(icon.glyph==="\ue81e"){
                line([[12,3],[22,8],[12,13],[2,8],[12,3]]);line([[3,12],[12,17],[21,12]]);line([[3,16],[12,21],[21,16]])
            }else if(icon.glyph==="\ue707"){
                line([[8,3],[3,3],[3,8]]);line([[16,3],[21,3],[21,8]]);line([[3,16],[3,21],[8,21]]);line([[21,16],[21,21],[16,21]])
                c.beginPath();c.arc(12,12,4,0,Math.PI*2);c.stroke();line([[12,6],[12,9]]);line([[12,15],[12,18]]);line([[6,12],[9,12]]);line([[15,12],[18,12]])
            }else if(icon.glyph==="\ue80f"){
                line([[2,11],[12,3],[22,11]]);line([[5,10],[5,21],[10,21],[10,15],[14,15],[14,21],[19,21],[19,10]])
            }else if(icon.glyph==="\ue721"){
                c.beginPath();c.arc(10,10,6.5,0,Math.PI*2);c.stroke();line([[15,15],[21,21]])
            }else if(icon.glyph==="\ue81c"){
                c.beginPath();c.arc(12,12,8.5,-Math.PI*.85,Math.PI*.95);c.stroke();line([[4,3],[4,8],[9,8]]);line([[12,7],[12,12],[16,14]])
            }else if(icon.glyph==="\ue897"){
                c.beginPath();c.arc(12,12,9,0,Math.PI*2);c.stroke();line([[12,11],[12,17]]);c.beginPath();c.arc(12,7,0.6,0,Math.PI*2);c.stroke()
            }
        }
        Connections { target: icon; function onInkChanged(){drawing.requestPaint()} function onGlyphChanged(){drawing.requestPaint()} }
    }
    Text { anchors.centerIn: parent; visible: !icon.drawn; text: icon.glyph; font.family: "Segoe MDL2 Assets"; font.pixelSize: Math.min(icon.width,icon.height); color: icon.ink }
}
