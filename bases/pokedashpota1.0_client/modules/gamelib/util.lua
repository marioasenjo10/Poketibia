function postostring(pos)
  return pos.x .. " " .. pos.y .. " " .. pos.z
end

function dirtostring(dir)
  for k,v in pairs(Directions) do
    if v == dir then
      return k
    end
  end
end

-- Pone a un personaje en una ventana a buen tamano. Los trajes a doble detalle (medida 67) solo ocupan el cuarto de abajo
-- a la derecha de su marco: se amplia al doble y se centra. El UICreature tiene que ir anclado por el centro.
local HD_REAL_SIZE = 67

function setPortrait(widget, outfit)
  if not widget.portraitSize then
    widget.portraitSize = widget:getWidth()
    widget.portraitLeft, widget.portraitTop = widget:getMarginLeft(), widget:getMarginTop()
  end
  local size, left, top = widget.portraitSize, widget.portraitLeft, widget.portraitTop
  local thing = outfit.type and outfit.type > 0 and g_things.getThingType(outfit.type, ThingCategoryCreature)
  if thing and thing:getRealSize() == HD_REAL_SIZE then
    left, top = left - math.floor(size * 0.66), top - math.floor(size * 0.46)
    size = size * 2
  end
  widget:setSize({ width = size, height = size })
  widget:setMarginLeft(left)
  widget:setMarginTop(top)
  widget:setOutfit(outfit)
end
