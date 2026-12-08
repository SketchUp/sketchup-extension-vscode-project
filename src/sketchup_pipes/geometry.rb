# Licensed under MIT; see LICENSE.md.

require 'json'

module SketchupPipes
  module Geometry
    DICTIONARY = 'SketchUpPipes'.freeze
    CONNECTORS_KEY = 'connectors'.freeze
    PIPE_SEGMENTS = 24
    ELBOW_STEPS = 16
    TAU = Math::PI * 2.0

    module_function

    # Creates a hollow straight pipe group and saves both connector ports.
    #
    # @param model [Sketchup::Model] The model receiving the pipe.
    # @param start_point [Geom::Point3d] The first connector position.
    # @param end_point [Geom::Point3d] The second connector position.
    # @param spec [PipeSpec] Material and user-entered dimensions.
    # @return [Sketchup::Group] The created pipe.
    def create_pipe(model, start_point, end_point, spec)
      direction = start_point.vector_to(end_point)
      length = direction.length
      raise ArgumentError, 'Pipe length must be greater than zero.' unless length.positive?

      direction.normalize!
      group = nil
      perform_operation(model, 'Create Pipe') do
        group = model.entities.add_group
        entities = group.entities
        outer_radius = spec.outer_diameter / 2.0
        inner_radius = outer_radius - spec.wall_thickness
        create_tube(entities, [ORIGIN, Geom::Point3d.new(0, 0, length)],
                    outer_radius, inner_radius)
        group.transformation = pipe_transformation(start_point, direction)
        group.material = material_for(model, spec.material)
        write_part_data(group, spec, 'pipe', length,
                        [[ORIGIN, Geom::Vector3d.new(0, 0, -1)],
                         [Geom::Point3d.new(0, 0, length), Z_AXIS]])
      end
      group
    end

    # Creates a hollow 90-degree elbow with two perpendicular connector ports.
    #
    # @param model [Sketchup::Model] The model receiving the elbow.
    # @param start_point [Geom::Point3d] The first connector position.
    # @param spec [PipeSpec] Material and user-entered dimensions.
    # @param bend_radius [Length, String] The user-entered centerline radius.
    # @return [Sketchup::Group] The created elbow.
    def create_elbow(model, start_point, spec, bend_radius)
      radius = bend_radius.is_a?(Length) ? bend_radius.to_f : bend_radius.to_s.to_l.to_f
      outer_radius = spec.outer_diameter / 2.0
      raise ArgumentError, 'Bend radius must be greater than the pipe outside radius.' unless radius > outer_radius

      group = nil
      perform_operation(model, 'Create 90 Degree Elbow') do
        group = model.entities.add_group
        entities = group.entities
        inner_radius = outer_radius - spec.wall_thickness
        stations = elbow_stations(radius)
        create_curved_tube(entities, stations, outer_radius, inner_radius)
        group.transformation = Geom::Transformation.translation(start_point)
        group.material = material_for(model, spec.material)
        write_part_data(group, spec, 'elbow_90', radius * Math::PI / 2.0,
                        [[stations.first[0], Geom::Vector3d.new(0, 0, -1)],
                         [stations.last[0], Geom::Vector3d.new(1, 0, 0)]],
                        'bend_radius' => radius)
      end
      group
    end

    def write_part_data(group, spec, part_type, centerline_length, connectors, extra = {})
      group.name = "#{part_type == 'pipe' ? 'Pipe' : '90 Degree Elbow'} - #{spec.designation}"
      group.set_attribute(DICTIONARY, 'part_type', part_type)
      group.set_attribute(DICTIONARY, 'material', spec.material)
      group.set_attribute(DICTIONARY, 'designation', spec.designation)
      group.set_attribute(DICTIONARY, 'standard_reference', spec.standard_reference)
      group.set_attribute(DICTIONARY, 'outer_diameter', spec.outer_diameter)
      group.set_attribute(DICTIONARY, 'wall_thickness', spec.wall_thickness)
      group.set_attribute(DICTIONARY, 'centerline_length', centerline_length)
      connector_data = connectors.map do |point, axis|
        { 'position' => point.to_a, 'axis' => axis.to_a }
      end
      group.set_attribute(DICTIONARY, CONNECTORS_KEY, JSON.generate(connector_data))
      extra.each { |key, value| group.set_attribute(DICTIONARY, key, value) }
    end

    def create_tube(entities, points, outer_radius, inner_radius)
      outer_rings = points.map { |point| circle_ring(point, X_AXIS, Y_AXIS, outer_radius) }
      inner_rings = points.map { |point| circle_ring(point, X_AXIS, Y_AXIS, inner_radius) }
      create_ring_faces(entities, outer_rings.first, outer_rings.last,
                        points.first, points.last, false)
      create_ring_faces(entities, inner_rings.first, inner_rings.last,
                        points.first, points.last, true)
      create_end_faces(entities, outer_rings.first, inner_rings.first, Geom::Vector3d.new(0, 0, -1))
      create_end_faces(entities, outer_rings.last, inner_rings.last, Z_AXIS)
    end

    def create_curved_tube(entities, stations, outer_radius, inner_radius)
      outer_rings = stations.map do |point, radial, _tangent|
        circle_ring(point, radial, Y_AXIS, outer_radius)
      end
      inner_rings = stations.map do |point, radial, _tangent|
        circle_ring(point, radial, Y_AXIS, inner_radius)
      end
      stations.each_index do |index|
        next if index == stations.length - 1

        create_ring_faces(entities, outer_rings[index], outer_rings[index + 1],
                          stations[index][0], stations[index + 1][0], false)
        create_ring_faces(entities, inner_rings[index], inner_rings[index + 1],
                          stations[index][0], stations[index + 1][0], true)
      end
      create_end_faces(entities, outer_rings.first, inner_rings.first,
                       Geom::Vector3d.new(0, 0, -1))
      create_end_faces(entities, outer_rings.last, inner_rings.last, stations.last[2])
    end

    def create_ring_faces(entities, start_ring, end_ring, start_center, end_center, inner)
      start_ring.each_index do |index|
        next_index = (index + 1) % start_ring.length
        vertices = [start_ring[index], start_ring[next_index],
                    end_ring[next_index], end_ring[index]]
        normal_hint = start_center.vector_to(start_ring[index]) +
                      end_center.vector_to(end_ring[index])
        normal_hint.normalize!
        if inner
          normal_hint = Geom::Vector3d.new(-normal_hint.x, -normal_hint.y, -normal_hint.z)
        end
        add_face(entities, vertices.values_at(0, 1, 2), normal_hint)
        add_face(entities, vertices.values_at(0, 2, 3), normal_hint)
      end
    end

    def create_end_faces(entities, outer_ring, inner_ring, normal)
      outer_ring.each_index do |index|
        next_index = (index + 1) % outer_ring.length
        vertices = [outer_ring[index], inner_ring[index],
                    inner_ring[next_index], outer_ring[next_index]]
        add_face(entities, vertices, normal)
      end
    end

    def add_face(entities, points, normal_hint)
      face = entities.add_face(points)
      raise 'Could not create pipe surface.' unless face

      face.reverse! if face.normal.dot(normal_hint) < 0
    end

    def circle_ring(center, first_axis, second_axis, radius)
      first_axis = first_axis.clone
      first_axis.normalize!
      second_axis = second_axis.clone
      second_axis.normalize!
      PIPE_SEGMENTS.times.map do |index|
        angle = TAU * index / PIPE_SEGMENTS
        first_distance = radius * Math.cos(angle)
        second_distance = radius * Math.sin(angle)
        offset = Geom::Vector3d.new(
          first_axis.x * first_distance + second_axis.x * second_distance,
          first_axis.y * first_distance + second_axis.y * second_distance,
          first_axis.z * first_distance + second_axis.z * second_distance
        )
        center.offset(offset)
      end
    end

    def elbow_stations(radius)
      (0..ELBOW_STEPS).map do |index|
        angle = Math::PI - (Math::PI / 2.0 * index / ELBOW_STEPS)
        point = Geom::Point3d.new(radius + radius * Math.cos(angle),
                                  0,
                                  radius * Math.sin(angle))
        radial = Geom::Vector3d.new(Math.cos(angle), 0, Math.sin(angle))
        tangent = Geom::Vector3d.new(Math.sin(angle), 0, -Math.cos(angle))
        [point, radial, tangent]
      end
    end

    def pipe_transformation(origin, direction)
      reference = direction.z.abs < 0.9 ? Z_AXIS : X_AXIS
      x_axis = reference.cross(direction)
      x_axis.normalize!
      y_axis = direction.cross(x_axis)
      y_axis.normalize!
      Geom::Transformation.axes(origin, x_axis, y_axis, direction)
    end

    def material_for(model, material_name)
      name = "SketchUp Pipes - #{material_name}"
      material = model.materials[name] || model.materials.add(name)
      material.color = material_name.downcase.include?('pvc') ? Sketchup::Color.new(220, 220, 205) : Sketchup::Color.new(150, 160, 170)
      material
    end

    def perform_operation(model, name)
      model.start_operation(name, true)
      yield
      model.commit_operation
    rescue StandardError
      model.abort_operation
      raise
    end
    private_class_method :perform_operation
  end
end
