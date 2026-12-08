# Licensed under MIT; see LICENSE.md.

module SketchupPipes
  class PipeTool
    SNAP_LINE_TOLERANCE = 1.mm

    def initialize(spec)
      @spec = spec
      @input_point = Sketchup::InputPoint.new
      @guide_input_point = Sketchup::InputPoint.new
      @start_point = nil
      @start_port = nil
      @direction = nil
      @current_point = nil
      @current_port = nil
    end

    def activate
      Sketchup.status_text = 'Click a pipe connector or any point to set the pipe start.'
    end

    def onMouseMove(_flags, x, y, view)
      @input_point.pick(view, x, y, @guide_input_point)
      return unless @input_point.valid?

      @current_point = constrained_endpoint(@input_point.position)
      unless @current_point
        @current_port = nil
        view.invalidate
        return
      end

      direction = current_direction
      @current_port = SnapIndex.nearest(Sketchup.active_model, @current_point, @spec, direction)
      @current_port = nil if @current_port && !aligned_endpoint?(@current_port)
      @current_point = @current_port[:point] if @current_port
      view.invalidate
    end

    def onLButtonDown(_flags, x, y, view)
      @input_point.pick(view, x, y, @guide_input_point)
      return unless @input_point.valid?

      if @start_point.nil?
        set_start(@input_point.position)
        @guide_input_point.copy!(@input_point)
        Sketchup.status_text = 'Click the pipe end. Matching ports snap when their axes align.'
      else
        finish_pipe(@input_point.position)
      end
      view.invalidate
    end

    def draw(view)
      @input_point.draw(view) if @input_point.display?
      if @start_point && @current_point
        view.drawing_color = Sketchup::Color.new(40, 130, 220)
        view.line_width = 2
        view.draw(GL_LINES, [@start_point, @current_point])
      end
      if @current_port
        view.draw_points([@current_port[:point]], 10, 3, Sketchup::Color.new(255, 170, 0))
      end
    end

    def getExtents
      bounds = Geom::BoundingBox.new
      bounds.add(@start_point) if @start_point
      bounds.add(@current_point) if @current_point
      bounds
    end

    def deactivate(view)
      view.invalidate
    end

    def suspend(view)
      view.invalidate
    end

    def onCancel(reason, view)
      @start_point = nil
      @start_port = nil
      @direction = nil
      @current_point = nil
      @current_port = nil
      Sketchup.status_text = reason.zero? ? 'Pipe start cleared.' : ''
      view.invalidate
    end

    private

    def set_start(point)
      @start_port = SnapIndex.nearest(Sketchup.active_model, point, @spec)
      @start_point = @start_port ? @start_port[:point] : point
      @direction = @start_port && @start_port[:axis]
      @current_point = @start_point
    end

    def finish_pipe(cursor_point)
      endpoint = constrained_endpoint(cursor_point)
      return unless endpoint

      direction = @start_point.vector_to(endpoint)
      return unless direction.length.positive?

      direction.normalize!
      snapped_port = SnapIndex.nearest(Sketchup.active_model, endpoint, @spec, direction)
      if snapped_port && aligned_endpoint?(snapped_port)
        endpoint = snapped_port[:point]
      end
      Geometry.create_pipe(Sketchup.active_model, @start_point, endpoint, @spec)
      @start_point = nil
      @start_port = nil
      @direction = nil
      @current_point = nil
      @current_port = nil
      Sketchup.status_text = 'Pipe created. Click to start another pipe or press Esc to exit.'
    end

    def constrained_endpoint(point)
      return point unless @start_point && @direction

      distance = @start_point.vector_to(point).dot(@direction)
      return nil unless distance.positive?

      @start_point.offset(@direction, distance)
    end

    def current_direction
      return @direction if @direction
      return nil unless @start_point && @current_point

      direction = @start_point.vector_to(@current_point)
      return nil unless direction.length.positive?

      direction.normalize!
      direction
    end

    def on_start_axis?(point, direction)
      projected = @start_point.offset(direction, @start_point.vector_to(point).dot(direction))
      projected.distance(point) <= SNAP_LINE_TOLERANCE
    end

    def aligned_endpoint?(port)
      return false if @start_port && !on_start_axis?(port[:point], @direction)

      direction = @start_point.vector_to(port[:point])
      return false unless direction.length.positive?

      direction.normalize!
      return false if @start_port && @direction.dot(direction) < SnapIndex::ALIGNMENT_DOT

      port[:axis].dot(direction) <= -SnapIndex::ALIGNMENT_DOT
    end
  end

  class ElbowPlacementTool
    def initialize(spec, bend_radius)
      @spec = spec
      @bend_radius = bend_radius
      @input_point = Sketchup::InputPoint.new
      @point = nil
    end

    def activate
      Sketchup.status_text = 'Click to place the 90-degree elbow start connector.'
    end

    def onMouseMove(_flags, x, y, view)
      @input_point.pick(view, x, y)
      @point = @input_point.position if @input_point.valid?
      view.invalidate
    end

    def draw(view)
      @input_point.draw(view) if @input_point.display?
    end

    def getExtents
      bounds = Geom::BoundingBox.new
      bounds.add(@point) if @point
      bounds
    end

    def onLButtonDown(_flags, x, y, view)
      @input_point.pick(view, x, y)
      return unless @input_point.valid?

      Geometry.create_elbow(Sketchup.active_model, @input_point.position, @spec, @bend_radius)
      Sketchup.status_text = 'Elbow created.'
      view.invalidate
    end

    def deactivate(view)
      view.invalidate
    end

    def suspend(view)
      view.invalidate
    end

    def onCancel(_reason, view)
      view.invalidate
    end
  end
end
