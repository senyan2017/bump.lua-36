local bump = require 'bump'

describe('World queries', function()
  local world

  before_each(function()
    world = bump.newWorld()
  end)

  local sorted = function(array)
    table.sort(array)
    return array
  end

  -------------------------------------------
  -- queryRect
  -------------------------------------------
  describe(':queryRect', function()
    it('throws an error when given an invalid rect', function()
      assert.error(function() world:queryRect(0,0,-1,-1) end)
    end)

    it('returns nothing when the world is empty', function()
      assert.same(world:queryRect(0,0,1,1), {})
    end)

    describe('when the world has items', function()
      local a, b, c, d
      before_each(function()
        a = world:add('a', 10,0, 10,10)
        b = world:add('b', 70,0, 10,10)
        c = world:add('c', 50,0, 10,10)
        d = world:add('d', 90,0, 10,10)
      end)

      it('returns the items inside/partially inside the given rect', function()
        assert.same(sorted(world:queryRect(55, 5, 20, 20)), {b,c})
        assert.same(sorted(world:queryRect(0, 5, 100, 20)), {a,b,c,d})
      end)

      it('only returns the items for which filter returns true', function()
        local filter = function(other) return other == a or other == b or other == d end
        assert.same(sorted(world:queryRect(55, 5, 20, 20, filter)), {b})
        assert.same(sorted(world:queryRect(0, 5, 100, 20, filter)), {a,b,d})
      end)
    end)
  end)

  -------------------------------------------
  -- queryPoint
  -------------------------------------------
  describe(':queryPoint', function()
    it('throws an error when given non-number coordinates', function()
      assert.error(function() world:queryPoint("a", 0) end)
      assert.error(function() world:queryPoint(0, "b") end)
    end)

    it('returns nothing when the world is empty', function()
      assert.same(world:queryPoint(0,0), {})
    end)

    describe('when the world has items', function()
      local a, b, c
      before_each(function()
        a = world:add('a', 10,0, 10,10)
        b = world:add('b', 15,0, 10,10)
        c = world:add('c', 20,0, 10,10)
      end)

      it('returns the items containing the given point', function()
        assert.same(sorted(world:queryPoint( 4,5)), {})
        assert.same(sorted(world:queryPoint(14,5)), {a})
        assert.same(sorted(world:queryPoint(16,5)), {a,b})
        assert.same(sorted(world:queryPoint(21,5)), {b,c})
        assert.same(sorted(world:queryPoint(26,5)), {c})
        assert.same(sorted(world:queryPoint(31,5)), {})
      end)

      it('the items are ignored when filter is present and returns false for them', function()
        local filter = function(other) return other ~= b end
        assert.same(sorted(world:queryPoint( 4,5, filter)), {})
        assert.same(sorted(world:queryPoint(14,5, filter)), {a})
        assert.same(sorted(world:queryPoint(16,5, filter)), {a})
        assert.same(sorted(world:queryPoint(21,5, filter)), {c})
        assert.same(sorted(world:queryPoint(26,5, filter)), {c})
        assert.same(sorted(world:queryPoint(31,5, filter)), {})
      end)
    end)
  end)

  -------------------------------------------
  -- querySegment
  -------------------------------------------
  describe(':querySegment', function()
    it('throws an error when given non-number coordinates', function()
      assert.error(function() world:querySegment("a", 0, 1, 1) end)
      assert.error(function() world:querySegment(0, "b", 1, 1) end)
      assert.error(function() world:querySegment(0, 0, "c", 1) end)
      assert.error(function() world:querySegment(0, 0, 1, "d") end)
    end)

    it('returns nothing when the world is empty', function()
      assert.same(world:querySegment(0,0,1,1), {})
    end)

    it('does not touch borders', function()
      world:add({'a'}, 10,0, 5,5)
      world:add({'c'}, 20,0, 5,5)

      assert.same(world:querySegment(0,5,  10,0),  {})
      assert.same(world:querySegment(15,5, 20,0),  {})
      assert.same(world:querySegment(26,5, 25,0),  {})
    end)

    describe('when the world has items', function()
      local a, b, c
      before_each(function()
        a = world:add('a',  5,0, 5,10)
        b = world:add('b', 15,0, 5,10)
        c = world:add('c', 25,0, 5,10)
      end)

      it('returns the items touched by the segment, sorted by touch order', function()
        assert.same(world:querySegment(0,5, 11,5),  {a})
        assert.same(world:querySegment(0,5, 17,5),  {a,b})
        assert.same(world:querySegment(0,5, 30,5),  {a,b,c})
        assert.same(world:querySegment(17,5, 26,5), {b,c})
        assert.same(world:querySegment(22,5, 26,5), {c})

        assert.same(world:querySegment(11,5, 0,5),  {a})
        assert.same(world:querySegment(17,5, 0,5),  {b,a})
        assert.same(world:querySegment(30,5, 0,5),  {c,b,a})
        assert.same(world:querySegment(26,5, 17,5), {c,b})
        assert.same(world:querySegment(26,5, 22,5), {c})
      end)

      it('filters out items when filter does not return true for them', function()
        local filter = function(other) return other ~= a and other ~= c end

        assert.same(world:querySegment(0,5, 11,5, filter),  {})
        assert.same(world:querySegment(0,5, 17,5, filter),  {b})
        assert.same(world:querySegment(0,5, 30,5, filter),  {b})
        assert.same(world:querySegment(17,5, 26,5, filter), {b})
        assert.same(world:querySegment(22,5, 26,5, filter), {})

        assert.same(world:querySegment(11,5, 0,5, filter),  {})
        assert.same(world:querySegment(17,5, 0,5, filter),  {b})
        assert.same(world:querySegment(30,5, 0,5, filter),  {b})
        assert.same(world:querySegment(26,5, 17,5, filter), {b})
        assert.same(world:querySegment(26,5, 22,5, filter), {})
      end)
    end)
  end)

  -------------------------------------------
  -- querySegmentWithCoords
  -------------------------------------------
  describe(':querySegmentWithCoords', function()
    it('throws an error when given non-number coordinates', function()
      assert.error(function() world:querySegmentWithCoords("a", 0, 1, 1) end)
      assert.error(function() world:querySegmentWithCoords(0, "b", 1, 1) end)
      assert.error(function() world:querySegmentWithCoords(0, 0, "c", 1) end)
      assert.error(function() world:querySegmentWithCoords(0, 0, 1, "d") end)
    end)

    it('returns nothing when the world is empty', function()
      local items, len = world:querySegmentWithCoords(0,0,1,1)
      assert.same(items, {})
      assert.equals(len, 0)
    end)

    describe('when the world has items', function()
      local a, b
      before_each(function()
        a = world:add('a',  5,0, 5,10)
        b = world:add('b', 15,0, 5,10)
      end)

      it('returns items with intersection coordinates and ti values', function()
        local itemInfo, len = world:querySegmentWithCoords(0,5, 20,5)
        assert.equals(len, 2)

        -- first hit is 'a'
        assert.equals(itemInfo[1].item, a)
        assert.truthy(itemInfo[1].x1)
        assert.truthy(itemInfo[1].y1)
        assert.truthy(itemInfo[1].x2)
        assert.truthy(itemInfo[1].y2)
        assert.truthy(itemInfo[1].ti1)
        assert.truthy(itemInfo[1].ti2)
        -- weight should have been removed
        assert.is_nil(itemInfo[1].weight)

        -- second hit is 'b'
        assert.equals(itemInfo[2].item, b)
        assert.is_nil(itemInfo[2].weight)
      end)

      it('returns intersection coords consistent with ti values', function()
        local x1, y1, x2, y2 = 0, 5, 30, 5
        local dx, dy = x2 - x1, y2 - y1
        local itemInfo, len = world:querySegmentWithCoords(x1, y1, x2, y2)
        assert.equals(len, 2)

        for i = 1, len do
          local info = itemInfo[i]
          assert.equals(info.x1, x1 + dx * info.ti1)
          assert.equals(info.y1, y1 + dy * info.ti1)
          assert.equals(info.x2, x1 + dx * info.ti2)
          assert.equals(info.y2, y1 + dy * info.ti2)
        end
      end)

      it('filters out items when filter does not return true for them', function()
        local filter = function(other) return other ~= a end
        local itemInfo, len = world:querySegmentWithCoords(0,5, 20,5, filter)
        assert.equals(len, 1)
        assert.equals(itemInfo[1].item, b)
      end)

      it('returns items sorted by touch order (same as querySegment)', function()
        local items1 = world:querySegment(0,5, 20,5)
        local itemInfo, len = world:querySegmentWithCoords(0,5, 20,5)
        local items2 = {}
        for i = 1, len do items2[i] = itemInfo[i].item end
        assert.same(items1, items2)
      end)
    end)
  end)
end)
