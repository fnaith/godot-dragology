class_name BuiltinFactory
extends RefCounted

static func create_element(p_type: String, p_id: String, p_props: Dictionary = {}) -> DragElement:
    match p_type:
        "rect":
            return RectElement.new(p_id, p_props)
        "circle":
            return CircleElement.new(p_id, p_props)
        "line":
            return LineElement.new(p_id, p_props)
        "polygon":
            return PolygonElement.new(p_id, p_props)
        "path":
            return PathElement.new(p_id, p_props)
        "text":
            return TextElement.new(p_id, p_props)
        "group":
            return GroupElement.new(p_id, p_props)
        "image":
            return ImageElement.new(p_id, p_props)
        _:
            push_error("BuiltinFactory: unknown element type '%s'" % p_type)
            return null
